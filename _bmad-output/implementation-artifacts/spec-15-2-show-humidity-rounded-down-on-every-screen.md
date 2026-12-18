---
title: 'Show humidity rounded down on every screen'
type: 'bugfix'
created: '2026-12-08'
status: 'done'
baseline_revision: '5cf12268568f000b16dd914e287527facce5200c'
baseline_commit: '3f21c6818c1338b0ad747dbd910e207181d682ed'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-15-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      Test.Flow.ConfirmTest fails in a tier 2 run when an earlier class in the same session has loaded the Python bridge.
    evidence: |-
      Reproduced on a stack in one session: HumidityTest, then ConfirmTest, fails with "The Python packages were copied after this process loaded them"; ConfirmTest alone passes. Two of three full tier 2 runs of this story failed this one class and the next run of each passed. Corrected by rework 1: the baseline tree fails the same way on its first run, and the cause is the first-run listing of the install's own job candidate, not the Python bridge (see Verification, Rework 1).
    location: >-
      src/OcuDocket/Test/Flow/ConfirmTest.cls, ci/tier.sh (one session runs every class)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** One stored humidity reading can show two numbers. Story 20.4 added `Formatter.HumidityDown` (rounded down) for the humidity tile, the KPI figure and task check 3's highest row. `Formatter.Humidity` still rounds half up, and it formats the storm warning's title and facts (`Flow/Shape.cls` L186) and the rule's threshold. So a stored 95.6 shows 95% on the tile and 96% in the storm warning. The owner ruled (U-128) that humidity rounds down everywhere.

**Approach:** Make `Formatter.Humidity` the one humidity format and have it round down. Switch every `HumidityDown` caller to `Humidity`, and keep `HumidityDown` only as a forwarder with no rounding of its own. The `Shape.cls` call site then serves the rounded-down text with no edit. Pin the result with one tier 2 test in which a stored 95.6 reads 95% in every place it shows. Let the README check compare a humidity percent as the screen shows it.

## Boundaries & Constraints

**Always:**
- `Formatter.Humidity(text)` gives the whole percent, rounded down (floored): `..Scaled(text, 0, 1) _ "%"`. Its input checks stay the same: a `$Double`, text, `.` and `-.` are refused.
- Every humidity percentage the server formats goes through `Formatter.Humidity`. That covers the warning's title and facts (Shape), task check 3's rows and its rule threshold (`Api/Humidity.cls`), and the tile and KPI figure (`Ops/HumidityKpi.cls`).
- `Formatter.HumidityDown(text)` keeps its signature. Its body is `Quit ..Humidity(text)`. Its doc says it is the same as `Humidity` and that `Humidity` is the one to call. No file under `src/` other than `Formatter.cls` and the tests calls it.
- `Percent`, `Share`, `ShareFigure` and `Money` keep rounding half up (half away from zero for money).
- A figure keeps the stored value as its `value`: `{"text":"95%","value":"95.6"}`.
- The screen shows the server's text. No client code rounds or formats a humidity figure.

**Never:**
- Edit any `src/OcuDocket/Flow/**` class, `python/ocudocket/engine/**` or `contract/**`. The design needs none of them.
- Touch a contended path: `web/src/**/settings/**`, `web/src/**/log/**`, `demo/**`, `src/OcuDocket/Api/Settings*`, or the `stop_buying*`, `shipping_rule*` and `remove_expired*` modules.
- Remove or change a `ci/seams.txt` line. Only a contract story does that (spine, "Test tiers and seams" row).
- Change the wording of a catalog entry, the README, `expected/` or the PRD.
- Add a NOT_CONSTANT entry or build SQL text from input.
- Run a test on slot D. Slot D is for compiling only.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Formatter rounds down | `Humidity("95.6")`, `"89.99"`, `"86.5"`, `"90.00"`, `"100"`, `.5`, `0` | `95%`, `89%`, `86%`, `90%`, `100%`, `0%`, `0%` | `"wet"`, `"."`, `"-."` and `$DOUBLE(1.5)` are refused as before |
| Alias | `HumidityDown(x)` for the same values | Equals `Humidity(x)` for each | Same refusals |
| Other percentages | `Percent("12.35")`, `ShareFigure(5,8)`, `Money("-.5")` | `12.4%`, `62.5%`, `-$0.50`: half up, unchanged | None expected |
| One stored 95.6 everywhere (tier 2) | A live fetch of weather-source an hour ago: current 95.6, forecast 80, 95.6, 70 (no humid period). One listed open `storm-warning` record of weather-source, 12 hours, highest 95.6 | GET `/v1/humidity`: `live.humidity` and `peak.humidity` are `{95%, 95.6}`. That warning's title is `Storm warning: high humidity for 12 hours, up to 95%.` and its highest fact is `{95%, 95.6}`. GET `/v1/kpis`: the humidity tile's `figure.text` is `95%`. GET `/v1/humidity/task-check`: `live.humidity.text` is `95%`. `Api.Humidity.CheckRows` of that served warning, as the recorded one, with figures `humid-period.highest = "95.6"`: the highest row's `now` and `expected` (the README's answer) read `95%`. None of the four answers holds `96%` | None expected |
| Recorded sample unchanged | The install's state | Task check 3: highest `100%`. Tile: the sample's 89.58 reads `89%`. README: `100%`. No `expected/` or README figure changes | None expected |
| README check, humidity percent | A copy whose `expected/supplied/2026-12-11/humidity.json` has `humid-period.highest = "95.6"` | The README line stating `95%` passes `ci/readme.py check`. Stating `96%` fails, naming the marker | `FAIL` line, exit 1 |
| Web shows the server's text | Tile fixture live reading `{text:"95%", value:"95.6"}` | The figure line reads `95%` and the host text holds no `96%` | None expected |
| Consumers (integration) | Strip, `/v1/humidity` warnings and a settled decision's copy, all through `Shape.Warning` | Every humidity figure in them is `Formatter.Humidity`'s text (pinned by the 95.6 row above through `/v1/humidity`) | None expected |

</intent-contract>

## Code Map

- `src/OcuDocket/Text/Formatter.cls` -- `Humidity` L73-77 (half up today, `Scaled(text, 0)`). `HumidityDown` L79-83 (`Scaled(text, 0, 1)`). `Scaled` L116-129 (the `down` flag cuts toward zero). `Percent` L60-71 and `ShareFigure` L49-58 keep half up.
- `src/OcuDocket/Flow/Shape.cls` -- READ ONLY. `FactOf` L185-187 formats a `humidity` fact with `Formatter.Humidity`. `WarningOf` passes each figure's text to `<kind>.warning.title` (`{highest}`). It needs no edit: it follows `Humidity`.
- `src/OcuDocket/Api/Humidity.cls` -- `CheckRows` L114 and L117 call `HumidityDown`, so switch them to `Humidity`. Doc L95-99 says "rounded down ... as they stand beside the rule"; reword it to say rounded down. `Rule` L192 formats the threshold with `Humidity`, so it now floors (the setting is a whole number, so the text is unchanged). `TaskCheck(context, data)` L57 and `Payload` (about L207) are the call paths. `ReadingOf` (about L276) uses the declaration's `Humidity`.
- `src/OcuDocket/Ops/HumidityKpi.cls` -- its own `Humidity(raw)` L89-94 calls `Formatter.HumidityDown`, so switch it to `Formatter.Humidity`. Doc L89-90 says "beside the rule's or more"; reword it. `Figure` L78-87 is the KPI's served figure.
- `ci/seams.txt` L110-111 -- pins the `Humidity` and `HumidityDown` declaration lines. Both lines stay unchanged, and `ci/signature.py check` must pass.
- `src/OcuDocket/Text/StormWarning.cls` L23 -- `storm-warning.warning.title` "Storm warning: high humidity for {length}, up to {highest}." Unchanged.
- `src/OcuDocket/Test/Text/FormatterTest.cls` -- `TestHumidityIsWholePercent` L104-115 asserts half up (`86.5` gives `87%`, `.5` gives `1%`). `TestHumidityDownIsWholePercentRoundedDown` L117-132 asserts `Humidity("89.58")` is `90%` (L128).
- `src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls` -- pins the old split (title and fact `96%`, row `95%` for 95.6). It loads `IssueKpiFixture` (`Load` pauses the reconciler; `Unload` resumes it and puts the install's record back). The reconciler fails a listed record whose issue is gone within about 5 s (`Flow/Reconciler.cls` header), so a listed test record needs it paused.
- `src/OcuDocket/Test/Api/HumidityTest.cls` -- the siblings for readings:
  - `Fetch`/`Put` L139-154 (`ReadingsFixture.MakeReading`);
  - `Rebuild` L115-123 (a feed command through the gate, which rebuilds the cubes);
  - `Envelope` L157 and `Tile` L164, plus the task-check dispatch L346 (`Test.Api.Capture.Dispatch`);
  - marks and `Clean` L105-112 (`ReadingsFixture.Mark` and `DeleteSince`);
  - the DW-390 test L330-352 (89.58 reads 89%);
  - L262 calls `HumidityDown`.
- `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` -- `TestTheHighestRowIsRoundedDown` L238-257. L245 fakes the fact text `"96%"`, which Shape no longer serves.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- `Record(uid, kind, state, source, highest)` L523 writes an `OcuHumidPeriod` record. `Load` L269.
- `src/OcuDocket/Flow/CandidateWriter.cls` -- `RecordListed(object, uid, at)`, as used by `ShapeTest.Make` L176-182.
- `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- `MakeReading` L87, `DeleteWhere` L95, `SetWeather`/`PutWeatherBack` L116-129, `Mark`/`DeleteSince` L144-153, `StepOne` L163.
- `ci/readme.py` -- the figure comparison is at L203-222 (`self.expected.same(value, stated)`). `AREAS = {"humidity": "1"}` L38. Module doc L13.
- `python/tests/test_readme_humidity.py` -- `whole_percent_down` L99. `ReadmeHumidityMarkers` L176-200 (copy-tree pattern).
- `web/src/app/humidity/humidity-tile.spec.ts` -- `reading(...)` fixture L28. The live case asserts the figure line L96.
- `web/src/app/humidity/*.html` and `web/src/app/task-check/` -- show `humidity.text` and the row texts only. There is no client rounding (`grep Math.round|toFixed|Intl` finds nothing in `web/src`).
- `mcp/` -- empty on this branch, so no MCP answer exists. Story 29.1 will add one.
- `expected/supplied/2026-12-11/humidity.json` (`humid-period.highest` `"100"`) and `docs/readme/53-humidity.md` L9 (`100%`) -- unchanged.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Formatter.cls` -- make `Humidity` the one humidity format:
  - its body is `Quit ..Scaled(text, 0, 1) _ "%"`;
  - its doc: whole percent rounded down (floored) wherever it shows, "95.6" is "95%", the one humidity format;
  - `HumidityDown` keeps its declaration line, and its body becomes `Quit ..Humidity(text)`;
  - its doc: the same as `Humidity`, which is the one to call. -- AD-15 (U-128).
- `src/OcuDocket/Api/Humidity.cls` -- call `Formatter.Humidity` at L114 and L117, and reword the `CheckRows` doc. -- task check 3's rows and the README's answer.
- `src/OcuDocket/Ops/HumidityKpi.cls` -- `Humidity(raw)` calls `Formatter.Humidity`. Reword its doc. -- the tile and the KPI figure.
- `src/OcuDocket/Test/Text/FormatterTest.cls` -- change both humidity tests:
  - `TestHumidityIsWholePercent` asserts the matrix's round-down values (`86.5` gives `86%`, `.5` gives `0%`, `95.6` gives `95%`, `89.99` gives `89%`, `100` gives `100%`) and keeps every refusal;
  - `TestHumidityDownIsWholePercentRoundedDown` asserts `HumidityDown(x)` equals `Humidity(x)` for the same values, in place of L128's `90%`;
  - the share, percent and money tests stay as they are. -- AC1, AC2.
- `src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls` -- rewrite it as the "one stored 95.6 everywhere" class. Keep its file and class name.
  - Setup and cleanup: the class loads `IssueKpiFixture` as today (reconciler paused, step 1 on). It also turns the weather feed off and stores readings with `ReadingsFixture`, using the marks, `DeleteSince` and `Clean` of the `HumidityTest` siblings.
  - The order inside the one `Test` method:
    1. store the live fetch of the matrix row;
    2. run one feed command through the gate (`HumidityTest.Rebuild`), which rebuilds the cubes;
    3. after that, write the `storm-warning` record of weather-source with highest `95.6` (`IssueKpiFixture.Record`) and mark it listed (`CandidateWriter.RecordListed`). No recompute runs after this write, so nothing withdraws the record.
  - Assert every cell of the matrix's "One stored 95.6 everywhere" row on the real call paths: `Capture.Dispatch` of `/v1/humidity`, `/v1/kpis` and `/v1/humidity/task-check`, and `Api.Humidity.CheckRows` on the warning as served, re-sourced `recorded-sample` like `HumidityTaskCheckTest.Warning`.
  - Assert that no answer body holds `96%`. The stored values stay as written.
  - `OnAfterOneTest` deletes the record by its uid, the readings and the feed events it wrote. `OnAfterAllTests` puts the weather setting back and unloads the fixture.
  - Rewrite the class doc as the new contract. -- AC3, the main consequence.
- `src/OcuDocket/Test/Api/HumidityTest.cls` -- L262 calls `Formatter.Humidity`. Reword the doc lines that say "beside the rule" (L7-8, L251-252, L330-331). -- one method.
- `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` -- L245's fake fact text becomes `"95%"`, as Shape now serves it. Reword the doc at L9-10 if needed. -- shared surface.
- `ci/readme.py` -- when a figure marker's owner is an area of `AREAS` (humidity) and the stated token ends in `%`, compare the token with the figure rounded down to a whole percent (`ROUND_FLOOR`). Every other comparison stays `self.expected.same`. Add one sentence to the module doc. -- the README answer as the screen shows it (AC4).
- `python/tests/test_readme_humidity.py` -- add a test on a copy, following the copy-tree pattern of `ReadmeHumidityMarkers` L181. In the copy, `humidity.json` has `humid-period.highest` `"95.6"`:
  - with the README part's highest line stating `95%`, `ci/readme.py check` exits 0;
  - with it stating `96%`, the check exits 1 with a FAIL line naming `humid-period.highest`. -- AC4 pin.
- `web/src/app/humidity/humidity-tile.spec.ts` -- add one case: a live reading `{text:'95%', value:'95.6'}` shows `95%` in the figure line, and the host text holds no `96%`. -- no client-side rounding.
- `src/OcuDocket/Ops/IssueKpiDeclaration.cls` / `src/OcuDocket/Ops/StormWarningKpi.cls` (or `Text/StormWarning.cls`), whichever is smallest -- [Lead ruling at spec validation, 2026-12-08, decide] the storm warning's product issue text (`storm-warning.issue.text`, "up to {highest} percent") writes `{highest}` rounded down to a whole number through the one formatter method (`Formatter.Humidity`, its `%` sign dropped, or one small helper beside it in `Formatter` that `Humidity` itself uses), so a stored highest of `95.6` reads "up to 95 percent". No other issue text and no stored value changes. Pin it with a tier 2 assertion (in `HumidityFigureScopeTest` or `IssueTextTest`) that fails on `95.6` and on `96`, and name its mutation. -- AD-15 Prevents names the product issue records; the story's "every place that shows it".
- DW-423 -- confirm, edit nothing: spine `ARCHITECTURE-SPINE.md` L331 (AD-15) and `EXPERIENCE.md` L334 already read "rounded down everywhere", and UX-DR151 in `epics.md` L689 does too. Record the AC3 test run and those lines under `## Auto Run Result` as DW-423's closing evidence. -- addresses DW-423.

- [x] [Smoke] Fresh-environment check (lead, 2026-12-08, one throwaway stack, each class in its own session as `ci/tier.sh` runs them): FormatterTest, HumidityTest, HumidityTaskCheckTest, IssueTextTest, HumidityFigureScopeTest all pass, then `OcuDocket.Test.Flow.ConfirmTest` fails 2 assertions in `TestAFailureInTheMiddleOfThePlanPutsEveryRowBackAndKeepsTheFailedEntry` ("the state version moved"); run again in reverse order on the same stack it fails the same way. DW-483 recorded the same class failing in 2 of 3 tier 2 runs of this story. -- Find the cause and fix it: (1) reproduce on a fresh stack of the BASELINE tree `5cf12268` (same class order) to learn whether this story's change causes it; (2) if it does (likely: the rewritten `HumidityFigureScopeTest` sends a command through the gate that a production job handles after the test returns, or leaves records, readings, feed events, a paused reconciler, a setting or the weather feed changed), make this story's tests own and settle their state (wait for the gate command's job to finish and the state version to stop moving before teardown ends; put back everything they changed) — Rule 19 hermeticity; (3) if the baseline fails the same way, record that evidence and do NOT edit `ConfirmTest` (Epic 10's) beyond what is needed — say so in the spec so the lead routes it. Pass: on one fresh stack, the classes above then `ConfirmTest`, forward and reversed, all green. Record the runs and the cause in the spec.

**Acceptance Criteria:**
- Given the formatter's humidity formats, when any humidity percentage is formatted, then `Formatter.Humidity` is the one method that rounds it, rounding down. `HumidityDown` forwards to it with no rounding of its own, and `grep -rn HumidityDown src/OcuDocket` finds only `Text/Formatter.cls` and `Test/Text/FormatterTest.cls`.
- Given shares, on-time and money figures, when they are formatted, then they still round half up (FormatterTest's share, percent and money tests are unchanged and green).
- Given one stored humidity of 95.6 in a reading, a forecast hour and a listed storm warning, when the tier 2 test reads the storm warning's title and facts, the humidity tile, task check 3's rows and its README answer, the KPI's served figure and task check 3's live reading, then each reads `95%` with value `95.6`, and the test fails if any of them shows `96%`. No MCP answer exists on this branch.
- Given `expected/` and the README, when the story is done, then no humidity figure has changed (the recorded sample's highest is whole, 100). `ci/readme.py check` passes, and it compares a humidity percent rounded down.
- Given AD-15 and the UX humidity row, when the story is done, then both read "rounded down everywhere", and the spec records the evidence that closes DW-423.

### Review Findings

Code review 1 (2026-12-08, full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 39 raw rows (each layer's sub-points counted), 21 kept in 11 entries, 18 rejected; 0 decision-needed, 9 patch, 2 defer. All 9 patches applied in the review pass (option 1); their mutation lines are under `## Verification`, "Code review (cr-1)". After the patches:
- slot D compiles the four changed classes clean;
- on `s152c`, `IssueTextTest` 7/7, `FormatterTest` 14/14 and `HumidityFigureScopeTest` 1/1 pass;
- F-14: `ci/tests/python-unit.test.sh` rc=0 (909 tests) and `ci/static-checks.sh` rc=0;
- `ci/tests/web.test.sh` rc=0, the tile spec 15/15, and `readme.test.sh`, `signature.test.sh`, `catalogs.py`, `layers.py` and `readme.py check` pass. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] E1: the class contracts do not name the `Shown` hook. The `IssueKpiDeclaration` header says a kind "may override Replaced" only, its `Text` doc says "any other value is written as given" (the storm warning's highest is now written rounded down), and the `StormWarningKpi` header names only `Replaced` [src/OcuDocket/Ops/IssueKpiDeclaration.cls:1-3,132-136; src/OcuDocket/Ops/StormWarningKpi.cls:1-7] -- low; fix-risk low (doc only); in-story; clear.
- [x] [Review][Patch] E2: the lead ruling's "fails on 96" for the issue text has no observed red; the `Formatter.Humidity` half-up mutation line does not list `IssueTextTest` [src/OcuDocket/Test/Ops/IssueTextTest.cls:133-148] -- low (Rule 19 line); fix-risk low (a mutation run on a throwaway stack); in-story; clear.
- [x] [Review][Patch] E3: `## Verification` "Shared surfaces" says `HumidityTaskCheckTest` L245 asserts the fractional `Formatter.Humidity` text (it now feeds the sentinel `fact-text`) and leaves out `IssueTextTest` [spec ## Verification] -- low; fix-risk low; in-story; clear.
- [x] [Review][Patch] E4: the web tile case cannot tell the server's text from a client that floors the value: its text `95%` is floor(95.6), so a template that floored `value` would pass "never rounds the value itself" [web/src/app/humidity/humidity-tile.spec.ts:105-111] -- low; fix-risk low (one added case with a text no rounding gives); in-story; clear.
- [x] [Review][Patch] E5: the new `ShareFigure(5, 8).text = "62.5%"` "still rounds half up" cannot fail on a rounding change (5/8 is exact), and `ShareFigure` never calls `Scaled`, so no recorded mutation reaches AC2's share rounding [src/OcuDocket/Test/Text/FormatterTest.cls:117] -- low; fix-risk low (1 line, plus a mutation line); in-story; clear.
- [x] [Review][Patch] E6: the README check's FAIL line for a humidity percent names the raw value ("states 96%, and ... says 95.6"), not the rounded-down figure it compared [ci/readme.py:224] -- low; fix-risk low (message text); in-story; clear.
- [x] [Review][Patch] E7: `check_copy_with_highest` repeats the copy-tree setup of `test_with_step_1_on_readme_py_reads_every_figure_marker_of_the_part_and_each_matches` line for line (Rule 2, weak reason: the spec said "follow the pattern") [python/tests/test_readme_humidity.py:181-195,199-214] -- low; fix-risk low (one shared helper); in-story; clear.
- [x] [Review][Patch] E8: the `test_readme_humidity.py` module doc does not state the new pin (a fractional highest is compared rounded down; 96% fails naming the marker) [python/tests/test_readme_humidity.py:1-12] -- low; fix-risk low (doc); in-story; clear.
- [x] [Review][Patch] E9: the `HumidityFigureScopeTest` class doc leaves out that `IssueKpiFixture.Load` compiles the test warning kind's catalog and declaration [src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls:9-12] -- low; fix-risk low (doc); in-story; clear.
- [x] [Review][Defer] E10: `IssueKpiDeclaration.ShownOf` is a near-copy of `Product/Analysis.ReplacedOf` (the same `Subclasses.Loaded` scan and `KindId` match); Design Notes' "Reuse (Rule 2): no new method" is stale [src/OcuDocket/Ops/IssueKpiDeclaration.cls:120-131; src/OcuDocket/Product/Analysis.cls:243-253] -- deferred: low, Rule 2 weak reason (the spec names the sibling it mirrors); one shared lookup means editing `Analysis.cls`, a production business process whose `ReplacedOf` only a tier 3 class pins, so it is not a two-way door: wontfix-accepted with reopen_if (ledger).
- [x] [Review][Defer] E11: the recorded cause of the tier 2 `ConfirmTest` failure does not match how tier 2 runs: `ci/tier.sh` runs each class in its own IRIS session (header L17-19), so the one-session reproduction is not what failed, and this story's rewritten `HumidityFigureScopeTest` now drives the gate (a long-lived production job) [deferred: DW-483] -- deferred: maybe-false, medium if true (a CI flake this story could raise); settled by reproducing on 5cf12268 and on this tree with separate sessions; appended to DW-483 (not re-filed).

Rejected:
- AA2/BH3a/ECH6 (low): Design Notes (5) says `deferred:` stays empty, but the frontmatter holds the ConfirmTest item. The fix is a spec-text edit. The item is DW-483.
- BH3c (low): the Tasks line still says L245 becomes `"95%"`. The fix is a spec-text edit, and the sentinel is the earlier review's stronger patch.
- BH7b (false): `ROUND_FLOOR` and the formatter's cut toward zero differ only below zero. A humidity is never negative, and the spec names `ROUND_FLOOR`.
- BH8a (false, spec-bound): the class loads `IssueKpiFixture`, as the spec's Tasks say ("loads IssueKpiFixture as today").
- BH8c (false): the `Kill ^OcuDocket.Clock("testOffset")` lines are not dead. They clear a global that a crashed earlier class could leave, which would shift the clock.
- BH10/ECH3/VG-O3 (low): the tier 1 source pin is exact-text and reads only `Formatter.cls`. Its `Scaled` callers elsewhere (`KpiDeclaration`, `ExpiredStockKpi`, `ExpiringStockKpi`) format counts and shares, not humidity. The tier 2 class pins every served humidity text, and widening the scan adds parsing for no reachable case.
- ECH1 (false): a mark of -1 needs an unreadable table. Guard stops the class unless an install has ended, and an install has these tables. The `HumidityTest` sibling uses the same pattern.
- ECH2 (low, theoretical): the unmarked-number scan does not see a floored humidity. No area figure in `expected/` is fractional (the highest is 100). It becomes real when one is.
- ECH4 (false, spec-bound): the matrix asks that none of the four answers holds 96%, and the stack's install data holds none.
- ECH5 (low): rows left by a killed run on a reused stack sit below the new marks. `ci/tier.sh` uses a fresh stack, a reused uid fails loudly, and a prefix purge adds code for a manual case.
- VG4 (low): "the stored value is as given" needs both copies of the parameters removed before it fails. The double copy is the safe state, so nothing is at risk.
- VG5 (low): a newer weather-source row would give a misleading red, never a false green. `ci/tier.sh` keeps the weather source hermetic.
- VG6 (false): AC5 is planning-text evidence outside the release tree, with no code to mutate.
- VG-O2 (false): QA's test and spec edits are uncommitted by protocol. The lead commits them with the review patches.
- AA-info (spec-bound): AD-22 "a test names a state, not its sentence". The matrix asks for the literal title, as the earlier tests did.

Code review 2 (2026-12-08, rework re-review of `3f21c681..HEAD`, full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 27 raw rows, 12 kept in 5 entries, 15 rejected; 0 decision-needed, 3 patch, 2 defer, no high, no medium left in-story. Each entry: severity, fix-risk, footprint, spec-status.

Checklist from round 1:
- `[Smoke]`: confirmed on the shipped code. On one stack `s152r` from HEAD, with the classes in this order:
  - `ApproveTest` first. It ran the stack's first step 2a recompute and listed `pack-first-list__all` during its run, and passed with 0 failed.
  - Then FormatterTest, HumidityTest, HumidityTaskCheckTest, IssueTextTest and HumidityFigureScopeTest, then `ConfirmTest` 19/19.
  - Reversed: those five in reverse, then `ConfirmTest` 19/19 again.
  - After the patches below, `reload` restored the post-install copy (no `OcuCandidate` table yet), and the patched `ConfirmTest`, run first, passed 19/19. `Rest()` listed `pack-first-list__all` before the tests.
  - Without the fix, the red depends on timing (see Verification, cr-2). With the fix, every recorded run is green.
- DW-483: confirmed fixed for the order the fresh check uses. It is not shown fixed in tier 2 order, which runs `ApproveTest` before `ConfirmTest`. Re-routed in the ledger to burndown, to be closed by a green `ci/tier.sh 2`.
- Other classes that count the state version after a first step 2a recompute: `ApproveTest`, the nearest sibling with no rest step, passed as the first class on a fresh stack. No failing class was found, so none was filed.

- [x] [Review][Patch] C1: `Rest()`'s doc, the class header and the 60-poll message misstate what it waits for and how fast:
  - They say "the install's own records". `Rest` runs after `PlantJob` and the change item's restart, so its recompute also writes the planted test job's candidates (whose KPI `CandidateKpiFixture.Attach` loads). `Waiting()` counts a waiting record of any kind in any head object.
  - They say "one reconcile a second". Each reconcile is a synchronous gate send (`Gate.Send`, 120 s) followed by `Hang 1`.
  - [src/OcuDocket/Test/Flow/ConfirmTest.cls:17-18,108-113,128] -- low; fix-risk low (doc and message text); in-story; clear.
- [x] [Review][Patch] C2: `Rest()` calls `SendCommand` through the string literal `"OcuDocket.Test.Product.IssueKpiFixture"`. Every other fixture call in the class goes through `..#Fixture`, and `CandidateKpiFixture` inherits `SendCommand`. [src/OcuDocket/Test/Flow/ConfirmTest.cls:116-120] -- low; fix-risk low (same method, same behavior); in-story; clear.
- [x] [Review][Patch] C3: after the 60th poll sets the error, `Rest()` still waits `Hang 1` before leaving the loop. [src/OcuDocket/Test/Flow/ConfirmTest.cls:128-129] -- low; fix-risk low (one `Quit`); in-story; clear.
- [x] [Review][Defer] C4: DW-483 is marked resolved without a tier 2 run [deferred: DW-483]. In tier 2, `ApproveTest` runs first and lists `pack-first-list__all` (the cr-2 probe). So the fresh-stack first-run cause is not shown to be the tier 2 cause; `Rest()`'s recompute and reconcile loop settles either state (inference). -- deferred: maybe-false, medium if true; settled by one green `ci/tier.sh 2` on this tree with `ConfirmTest` 19/19; routed owner=burndown.
- [x] [Review][Defer] C5: `Rest()` repeats `IssueKpiFixture.ListRecorded`'s loop (one recompute, then reconciles with a pause) in a test class, and the spec names neither sibling (Rule 2, weak reason) [src/OcuDocket/Test/Flow/ConfirmTest.cls:114-133; src/OcuDocket/Test/Product/IssueKpiFixture.cls:104-134]. -- deferred: low; the stop rule and errors differ, and moving it into the fixture is more than 15 lines, so it is not a two-way door: wontfix-accepted, reopen_if a second class needs the rest (DW-488).

Rejected (cr-2):
- BH2 (false): "the polling loop contradicts the cause". `Rest`'s recompute and its first synchronous reconcile are two reconciles, enough for the issue and the listing on that stack. The loop is a bounded margin for a record whose issue the product has not raised yet. `WaitingCondition` is the reconciler's own rule for pending work (`Reconciler.Waits`).
- BH4/VG3 (false): "residual risk not routed (ApproveTest)". The lead's rule is to file a class only on a shown failure, and `ApproveTest`, first on a fresh stack, passed (see the checklist).
- BH5/AA3/VG-O1 (low): the stale Python-bridge wording in the frontmatter `deferred:` item, triage row L209 and the DW-483 heading. The fix would edit the spec or the ledger body. The ledger's trailer carries the corrected cause.
- BH8 (low): bookkeeping counts in the Rework 1 block. The fix is a spec-text edit.
- ECH1 (false): the test job's issues outlive `Clean` into the first test. Every Confirm's recompute already writes and lists the job's candidates, and `ConfirmTest` passed 19/19 in four runs, reversed order included.
- ECH2 (false, pre-existing): the version is put back at teardown while records stay listed. `TearDown` restoring `^OcuDocket.State` is Epic 10's design. The listing writes used to land inside the tests.
- ECH3 (low, theoretical): the worst case is 60 reconciles at the gate's 120 s each. It needs every reconcile to stall, and the wait is bounded.
- ECH6/AA1 (false after cr-2): the Pass condition "not shown for the shipped code". The review ran it on `s152r`, forward and reversed (see the checklist and Verification).
- VG1 (low): add a `Test` method to pin `Waiting()`. Its parts are already pinned: the `WaitingCondition` SQL form (`ReconcileRulesTest` L51, L233) and `CountRows` with `WaitingCondition` (`ReconcilerTest` L313). The `Rest()` call has its mutation. A 20th method would change a shared count to pin ten lines of test setup.
- VG2 (false as hermeticity): `ConfirmTest` now depends on other classes' leftovers. An unlistable waiting record fails the class loudly before any test, and no class has been shown to leave one. Its misattributing message is fixed by C1.
- AA4 (false): "item (3)'s routing was skipped". The lead's prompt rules `ConfirmTest` a footprint extension, and a trial three-way merge of the class with `OCD-epic12`'s version (`git merge-file`) is clean.
- AA5 (false): "the loop goes beyond what is needed" (see BH2).
- AA6 (low): the Design Notes footprint list leaves out `ConfirmTest.cls`. That is a spec-text edit. The cycle log's `dev_complete` records `footprint_ext=ConfirmTest.cls(Epic_10)`.

## Spec Change Log

- Lead ruling at spec validation (2026-12-08, category decide): the planner's deferred item (the storm warning issue text writes the stored highest as given) is in scope for this story, as a Tasks item. Why: AD-15's Prevents names the product issue records, the AC says every place that shows the reading, and the change is small and reversible; it needs no Flow, engine, contract or contended edit.
- 2026-12-08, lead: rework iteration 1 (trigger: fresh-environment check red). Spec re-opened `in-progress` with one `[Smoke]` item; the review's patches and QA's test are committed in the rework commit.

## Review Triage Log

### 2026-12-08 — Review pass
- verdicts: 29 findings — high 0, medium 0, low 21, false 8, maybe-false 0
- findings:
  - `[false]` `reject` Blind Hunter: `HumidityFigureScopeTest` could delete every row when `Mark` answers -1 — `DeleteSince` runs `DeleteWhere`, which selects first and answers -1 without deleting when the table cannot be read (SQLCODE < 0), so a -1 mark never reaches a delete; the same marks pattern is `HumidityTest`'s.
  - `[low]` `reject` Blind Hunter: `StormWarningKpi.Shown` throws on a non-decimal `highest` — `OcuHumidPeriod.highest` is a required Numeric, so its text is a decimal; the throw is the formatter's loud refusal, and a guard adds a branch for an unreachable state.
  - `[low]` `reject` Blind Hunter: `IssueTextTest` leaves the `Shown` hook mostly untested — the storm warning's override is pinned by mutation (`Shown` answers `params` goes red); the default `Shown` and the no-declaration branch change no text.
  - `[low]` `reject` Blind Hunter: `HumidityDown` is dead code — kept on purpose: `ci/seams.txt` pins its declaration and only a contract story removes it (spec Design Notes, F-13 check).
  - `[low]` `reject` Blind Hunter: `readme.py` uses `ROUND_FLOOR`, the formatter cuts toward zero — the spec names `ROUND_FLOOR`; a humidity is never negative, so the two agree on every reachable value.
  - `[low]` `patch` Blind Hunter: stale "beside the rule's or more" comments — reworded in `test_readme_humidity.py` (module doc and `whole_percent_down`) and `FormatterTest` class doc; `HumidityTest`'s DW-390 test still describes a threshold test, which it is.
  - `[low]` `patch` Blind Hunter: doc comments rejoined into overlong lines — re-wrapped in `Api/Humidity.cls` and `Ops/HumidityKpi.cls`; `HumidityTest.cls`'s header line was already that long before this story.
  - `[low]` `patch` Blind Hunter: unused `class` variable in `FormatterTest.TestHumidityIsWholePercent` — deleted. The assertions in `HumidityFigureScopeTest.Rebuild` called from `OnAfterAllTests` stay: they mirror `HumidityTest.Rebuild`, which the spec names as the sibling.
  - `[false]` `reject` Edge Case Hunter: `Shown` fails on malformed `highest` — same evidence as Blind Hunter's second row: the stored value is a Numeric.
  - `[low]` `reject` Edge Case Hunter: `ShownOf` when the declaration is not loaded — an issue text of a kind whose declaration is not loaded is not written; the lookup is the one `Subclasses.Loaded` that the declarations already use.
  - `[low]` `reject` Edge Case Hunter: empty or null `highest` — unchanged behavior; `Shown` leaves it as given, as `Text` did before.
  - `[low]` `reject` Edge Case Hunter: `readme.py` floors every `%` of an area owner — `AREAS` holds only the humidity area, and the spec words the rule by area.
  - `[low]` `reject` Edge Case Hunter: `ROUND_FLOOR` of a negative value — a humidity is never negative (see above).
  - `[low]` `reject` Edge Case Hunter: a non-numeric figure that equals its token — the token pattern requires a number, and `shown is None` fails the check loudly, which is the intent.
  - `[false]` `reject` Edge Case Hunter: `Clean` no longer purges issues of the kind — the old purge was of the fixture's test kind; the new test writes one `storm-warning` record by uid and no issue, and a kind-wide purge of `storm-warning` would delete the install's own.
  - `[low]` `reject` Edge Case Hunter: `Get` on a non-200 answer lets the next line fail — the test fails either way, and the 200 assertion names the URL.
  - `[false]` `reject` Edge Case Hunter: `rowsText` empty passes the no-96% check — the earlier `AssertTrue($IsObject(served))` fails in that case, so the test is red.
  - `[low]` `patch` Edge Case Hunter: `FormatterTest` class doc still says "beside a rule" — reworded (same fix as the stale comments row).
  - `[low]` `reject` Edge Case Hunter: issues analyzed before this change keep the old text — the issue text is written when the analysis is requested, and a fresh install has none; theoretical for a release with one install path.
  - `[false]` `reject` Edge Case Hunter: a fractional threshold setting reads "89%" — the `humidity-threshold` setting is a whole number (Design Notes, decided in-stage 6).
  - `[false]` `reject` Edge Case Hunter (claim): share, percent and money assertions sit in the humidity test — the existing share, percent and money test methods are unchanged and green; the added lines are the matrix's "Other percentages" row.
  - `[low]` `reject` Edge Case Hunter (claim): the `HumidityTest` doc rewording range — the lines the spec names were reworded (`HumidityTest.cls` L7-8 and L262); the others (L251-252, L330-331) describe the DW-390 threshold test and read true.
  - `[low]` `patch` Verification Gap: `TestTheHighestRowIsRoundedDown` fed a fact text equal to its rounded-down value, so "now is formatted from the value" and "the fact is not changed" could not fail — the fact text is now the sentinel `fact-text`; the new mutation (now taken from the fact's text) goes red.
  - `[low]` `patch` Verification Gap: mutation lines missing for the `HumidityDown` forwarder and the `CheckRows` expected branch — both mutations applied on `s152`, red, reverted; the lines are in `## Verification`.
  - `[false]` `reject` Verification Gap: the no-96% check on `rowsText` is vacuous when the warning is not served — same as the Edge Case Hunter row, the served-object assertion fails first.
  - `[false]` `reject` Verification Gap: `Shown` on a non-decimal `highest` — same evidence as above.
  - `[low]` `reject` Verification Gap: the first tier 2 run's `ConfirmTest` failure has no recorded cause — recorded under `## Auto Run Result`: in one session, any class that loads the Python bridge before `ConfirmTest` makes it fail with "The Python packages were copied after this process loaded them"; `HumidityTest`, which this story changes in one line, does it, so the cause is a process-order effect that is not in this change.
  - `[low]` `reject` Intent Alignment: the issue text is a surface beyond the three named areas — it is the lead's ruling at spec validation (Spec Change Log) and is pinned by `IssueTextTest`.
  - `[low]` `reject` Intent Alignment: the web case feeds a mocked reading, and the threshold line has no assertion of its own — the web case pins "no client rounding" (the intent's own line), and `HumidityTest` pins the rule's `90%` threshold text on the call.

### 2026-12-08 — Review pass (rework 1, diff of `ConfirmTest.cls` and the spec's Rework 1 block)
- verdicts: 21 findings — high 0, medium 0, low 19, false 2, maybe-false 0
- findings:
  - `[low]` `patch` Blind Hunter: `Rest`/`Waiting` copy `Reconcile.WaitingCondition`, name two tables and skip `HeadObjects` — `Waiting()` now counts `AfterInstall.CountRows(object, WaitingCondition())` over `HeadObjects()`, as `Reconciler.Waits` does. The missing `since` filter is kept on purpose: a stuck old row fails the class loudly.
  - `[low]` `patch` Blind Hunter: `Waiting()` answers 0 when the SQL fails — `CountRows` answers -1 for an unreadable table; `Waiting()` returns -1 and `Rest()` answers an error status.
  - `[low]` `reject` Blind Hunter: a zero count at one instant does not prove the version has stopped — `listedAt` is the last write of a record's listing (after `issueUid`), so zero means both are written; an extra reconcile-and-compare adds a branch for no shown case.
  - `[low]` `patch` Blind Hunter: the timeout message says "one minute" for 60 polls — reworded to "60 polls". The rest of the row (no test of `Rest`, the fixture name) is rejected: `Rest` runs at the start of every `ConfirmTest` run, and `IssueKpiFixture.SendCommand` is the sibling the class already uses.
  - `[low]` `reject` Edge Case Hunter: 60 s is under `Reconcile`'s `ReadyWithin` (120 s) — a record with no product issue is not part of a fresh install; the class fails loudly if it ever is.
  - `[low]` `reject` Edge Case Hunter: one transient `SendCommand` error ends the loop — the class failing loudly on an error is intended.
  - `[low]` `reject` Edge Case Hunter: no `since` filter or kind check — same as the first Blind Hunter row.
  - `[low]` `patch` Edge Case Hunter: `Waiting()` reads SQLCODE < 0 as zero — same fix as the second Blind Hunter row.
  - `[low]` `patch` Edge Case Hunter: only two head tables are named — `HeadObjects()` now, as the first Blind Hunter row.
  - `[low]` `patch` Edge Case Hunter: the waiting rule is written out again — `WaitingCondition()` is called now.
  - `[low]` `reject` Edge Case Hunter: the exit does not prove the version is at rest — same as the third Blind Hunter row.
  - `[low]` `reject` Edge Case Hunter (claim): a record failed after `ReadyWithin` still moves the version after `Rest` returns — a fresh install's records are listed within the polls; theoretical.
  - `[low]` `patch` Verification Gap: no mutation pins the wait loop, and `Waiting()` fails open — the second Blind Hunter row for the fail-open; the loop mutation (`Waiting()` answers 0) was run on a fresh stack and stays green, which the spec's Rework 1 block records: the loop is a margin, the `Rest()` call is the pin.
  - `[low]` `reject` Verification Gap: the `poll = 60` error path is never exercised — it needs a record the reconcile can never list; theoretical on a fresh install.
  - `[low]` `reject` Verification Gap: the reconciler timer is not paused and the install's state is not put back — the install's records stay listed, which the reverse-order run (green) showed to be harmless; the reconciler timer has nothing left to write.
  - `[low]` `patch` Verification Gap: the class header does not mention `Rest` — one sentence added.
  - `[false]` `reject` Intent Alignment: the fix edits `ConfirmTest`, not this story's tests — the baseline shows the same first-run failure, which the spec's item (3) allows, and the edit is test-owned state only.
  - `[false]` `reject` Intent Alignment: the diff holds no run evidence — the runs are in the spec's Rework 1 block.
  - `[low]` `reject` Intent Alignment: no test of `Rest` or `Waiting` — see the fourth Blind Hunter row.
  - `[low]` `patch` Intent Alignment: other head objects than two are not waited on — same fix as the first Blind Hunter row.
  - `[low]` `reject` Intent Alignment: `Rest` changes shared state (the install's listed candidates) — it is the intent: the install rests before the class counts the version.

## Design Notes

**Architecture decisions governing this story:**
- AD-15: one formatter, and humidity a whole percent rounded down wherever it shows, as amended for U-128. "The screen never formats a number".
- AD-28: one class shapes every warning, so the strip, `/v1/humidity` and a decision's copy all follow `Shape.FactOf`.
- AD-20: the tile's live, stale and recorded states, which are unchanged.
- AD-21: `expected/` is the only home of a figure. No figure changes, so the 'Rounded figures' Conventions row does not apply: the humidity area has no `ROUNDED` names.
- AD-22: the tiers.
- AD-25: the MCP server shows the server's text, when Story 29.1 builds it.

No AC contradicts an AD.

**F-13 check of the lead's design (retire `HumidityDown`).** The spine's Conventions row "Test tiers and seams" says only a contract story changes or removes a `ci/seams.txt` line, and `HumidityDown` is pinned at `ci/seams.txt` L111. Removing it would need a ruling, so this design keeps the method as a forwarder instead. The served results are identical either way, and no class on `OCD-epic12`, `OCD-epic13`, `OCD-epic14` or the feature branch calls it outside these files (`git grep`, 2026-12-08). Retiring it is left to a later contract story.

**Decided in-stage:**
- (1) Keep `HumidityDown` as a forwarder (the F-13 check above).
- (2) The 95.6 test rewrites `HumidityFigureScopeTest`, because its premise (where the round-down form stops) is now void and it already pauses the reconciler. It is not a new class: its tier-2 and package lists stay the same.
- (3) The storm warning in the test is a real `storm-warning` record of weather-source, so the real catalog's title is pinned through GET `/v1/humidity`. It is written after the rebuild so that no recompute withdraws it.
- (4) `ci/readme.py` floors a humidity percent. Without this, the README could not state a fractional highest as the screen shows it.
- (5) The storm warning's issue text is in scope by the lead's ruling at spec validation (Spec Change Log). Built as a hook: `IssueKpiDeclaration.Shown(params)` answers the parameters unchanged, `IssueKpiDeclaration.Text` runs it through the loaded declaration of the kind (`ShownOf`, the same lookup `Product/Analysis.cls` uses for `Replaced`), and `StormWarningKpi.Shown` writes `highest` through `Formatter.Humidity` with its `%` dropped. No catalog wording, stored value or other issue text changes; `deferred:` stays empty.
- (6) The threshold: `Rule` now floors it too. The `humidity-threshold` setting is a whole number, so the text is unchanged.

**Product numbers (U-128 consequences):** none change. `expected/supplied/2026-12-11/humidity.json` `humid-period.highest` stays 100. README `53-humidity.md` L9 stays `100%`. The sample's tile figure was already `89%` (Story 20.4). No PRD product target is touched.

**Public text:** no catalog, README or UX wording changes, so nothing goes to the veto window.

**Reuse (Rule 2):** no new method. `HumidityDown` forwards to `Humidity`. The test reuses `IssueKpiFixture`, `ReadingsFixture`, `Capture` and the `HumidityTest` and `HumidityTaskCheckTest` helpers, and the README test reuses `ReadmeHumidityMarkers`' copy pattern.

**Integration (Rule 1/2):** this story introduces no service.
- Consumes: `Formatter`, `Shape.Warning`, `Api.Humidity` and `Ops.HumidityKpi`.
- Consumed-by:
  - the strip's storm-warning row (Epic 10/11) and a settled decision's copy, both through `Shape`;
  - the humidity tile and task check 3 (web, which shows the server's text);
  - Story 29.1 (the MCP tools, which pass the server's text).

**Ledger inbox (Rule 17):** DW-423 is addressed by the DW-423 task and the last AC.

**Footprint extensions (report):**
- Owned: `src/OcuDocket/Text/Formatter.cls`, `web/src/app/humidity/humidity-tile.spec.ts`.
- Extensions: `src/OcuDocket/Ops/IssueKpiDeclaration.cls`, `src/OcuDocket/Ops/StormWarningKpi.cls`, `src/OcuDocket/Test/Ops/IssueTextTest.cls` (the issue text, by the lead's ruling), `src/OcuDocket/Api/Humidity.cls`, `src/OcuDocket/Ops/HumidityKpi.cls`, `src/OcuDocket/Test/Text/FormatterTest.cls`, `src/OcuDocket/Test/Api/HumidityFigureScopeTest.cls`, `src/OcuDocket/Test/Api/HumidityTest.cls`, `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls`, `ci/readme.py`, `python/tests/test_readme_humidity.py`.

No contended path, Flow class, engine module or contract file is touched. No browser or install-tier case is added, so the `install-probes` timeout stays as it is (DW-121 n/a).

## Verification

**Setup:**
- Every call exports `TMPDIR=<tmp>/claude-501/s/851417473519/scratchpad`.
- Tier 2 runs only on the throwaway stack `s152`. Slot D (`ocudocket-slot-d`, namespace `SC`, after `iris_server_info` shows 2026.1 on web port 52863) is for compiling only.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-152; bash ci/release-tree.sh --ref "$t" "$D"`.
- Class call (C is the class): `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s152 SC > "$TMPDIR/C.log" 2>&1`.

**Commands:**
- (loop) `grep -rn HumidityDown src/OcuDocket` -- expected: only `Text/Formatter.cls` and `Test/Text/FormatterTest.cls`.
- (loop) `python3 -I ci/signature.py check && python3 -I ci/catalogs.py check && python3 -I ci/readme.py check && python3 -I ci/layers.py check && bash ci/static-checks.sh` -- expected: exit 0, and the seams are unchanged.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0, including the new `test_readme_humidity` case.
- (loop) `(cd web && npx ng test --watch=false) > "$TMPDIR/web.log" 2>&1; echo rc=$?` -- expected: rc=0, including the new tile case. Run `npm ci --ignore-scripts` in `web/` first only if `node_modules` is missing.
- (loop) Slot D, compile only: `iris_doc_load` and `iris_doc_compile` of each changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name s152 --from "$D" > "$TMPDIR/s152.log" 2>&1; echo rc=$?` -- expected: rc=0. If it refuses for the cap, retry once with `OCD_STACK_CAP=8`.
- (loop) On `s152`, one class per call: `OcuDocket.Test.Text.FormatterTest`, `OcuDocket.Test.Api.HumidityFigureScopeTest`, `OcuDocket.Test.Api.HumidityTest`, `OcuDocket.Test.Api.HumidityTaskCheckTest`, `OcuDocket.Test.Flow.ShapeTest` -- expected: each total equals its `Test` methods, with 0 failed.
- (loop) `bash ci/stack.sh down --name s152` -- expected: gone, and `docker compose ls -a | grep ocd-epic-15` shows no stack of this story.
- (loop) `bash ci/tests/readme.test.sh && bash ci/tests/signature.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. Wait for it.
- (once) `bash ci/tests/web.test.sh > "$TMPDIR/webfull.log" 2>&1; echo rc=$?` -- expected: rc=0.

**Shared surfaces:**
- The text of `Formatter.Humidity` for a fractional value, which every humidity figure serves. It is asserted by `FormatterTest`, `HumidityFigureScopeTest`, `HumidityTaskCheckTest.TestTheHighestRowIsRoundedDown` (its rows, worked from the fact's value; the fact's own text there is the sentinel `fact-text`) and `IssueTextTest.TestTheHighestIsWrittenRoundedDownAsTheScreenShowsIt` (the issue text's highest), and searched for in every test tree: no other test asserts a half-up humidity text.
- The README check's comparison of a humidity percent (`readme.test.sh`, `test_readme_humidity.py`).
- `ci/seams.txt`, which is unchanged.

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19)** (apply, observe red, revert, then check that `git status --short` is unchanged):

| Mutation | Red test |
| --- | --- |
| `Formatter.Humidity` back to half up (`Scaled(text, 0)`) | `FormatterTest.TestHumidityIsWholePercent`, and `HumidityFigureScopeTest` (the title and the highest fact read 96%) |
| `Ops/HumidityKpi.cls` `Humidity` formats half up (`$Normalize(raw, 0) _ "%"` as its text) | `HumidityFigureScopeTest` (the tile and `live`/`peak` read 96%) |
| `Api/Humidity.cls` `CheckRows` formats the highest row half up | `HumidityFigureScopeTest` (the row's `now` and `expected` read 96%) |
| `Scaled`'s `down` default set to 1 (everything floors) | FormatterTest's percent and share tests (AC2) |
| `ci/readme.py` compares a humidity percent exactly again | the new `test_readme_humidity` case (the `95%` README fails) |
| The tile template shows `live.humidity.value` instead of `.text` | the new `humidity-tile.spec.ts` case |
| `StormWarningKpi.Shown` answers `params` unchanged (the issue text writes `95.6`) | `IssueTextTest.TestTheHighestIsWrittenRoundedDownAsTheScreenShowsIt` |

mutation: `Formatter.Humidity` back to `Scaled(text, 0)` -> red `FormatterTest.TestHumidityIsWholePercent` (95.6, 89.99, 86.5, .5) and `HumidityFigureScopeTest` (live, peak, title, highest fact, tile, task check live, highest row, and the four no-96% checks); reverted.
mutation: `Ops/HumidityKpi.Humidity` text from `Scaled(raw, 0) _ "%"` -> red `HumidityFigureScopeTest` (live, peak, tile, task check live, three no-96% checks); reverted.
mutation: `Api/Humidity.CheckRows` highest row's `now` from `Scaled(top, 0) _ "%"` -> red `HumidityFigureScopeTest` (the row's `now`, rows no-96%); reverted.
mutation: `Scaled` rounds half up never (`'down && (` to `0 && (`, everything floors) -> red `FormatterTest` (the percent and money carry tests; `Share` and `ShareFigure` do their own rounding and never call `Scaled`, so their mutation is the code review line below); reverted.
mutation: `StormWarningKpi.Shown` answers `params` -> red `IssueTextTest` ("up to 95.6 percent"); reverted.
mutation: `ci/readme.py` compares a humidity percent exactly (`if False:` for the new branch) -> red `test_readme_humidity` (the `95%` README line); reverted.
mutation: `humidity-reading.component.html` shows `live.humidity.value` and a `%` -> red `humidity-tile.spec.ts` "shows the server's text of a fractional reading"; reverted.
mutation: `Formatter.HumidityDown` body `Quit ..Scaled(text, 0) _ "%"` (rounds on its own) -> red `FormatterTest.TestHumidityDownIsWholePercentRoundedDown` (95.6, 89.58, 89.99, 86.5, .5 read differently through the two); reverted on `s152`.
mutation: `Api/Humidity.CheckRows` highest row's `expected` from `Scaled(level, 0) _ "%"` -> red `HumidityTaskCheckTest.TestTheHighestRowIsRoundedDown` ("expected reads 95%"); reverted on `s152`.
mutation: `Api/Humidity.CheckRows` highest row's `now` text taken from the served fact's text (the sentinel `fact-text`) -> red `HumidityTaskCheckTest.TestTheHighestRowIsRoundedDown` ("now reads 95%", "with no figures now still reads 95%"); reverted on `s152`.

**QA (stage qa-1):**
- (QA) `python/tests/test_humidity_one_format.py` -- tier 1 source pin for AC1 and AC2, which no served text can show: only `Text/Formatter.cls` and `Test/Text/FormatterTest.cls` name `HumidityDown`; `Humidity` cuts and `HumidityDown` only forwards; no format other than `Humidity` asks `Scaled` to cut. Python unit tests 909 pass (906 + 3); `ci/static-checks.sh` rc=0.
- Gap closed: AC1's "no file under `src/` other than the formatter and its test calls `HumidityDown`" had no test (a caller of `HumidityDown` serves the same text). The mutations ran on a scratch copy of `src/OcuDocket` and the test, never on the working tree.

mutation (QA, AC1): `Ops/HumidityKpi.Humidity` calls `HumidityDown` again -> red `test_humidity_one_format.test_only_the_formatter_and_its_test_name_humidity_down`; reverted on the copy.
mutation (QA, AC1): `Formatter.HumidityDown` gets rounding of its own (`Quit ..Scaled(text, 0) _ "%"`) -> red `test_humidity_one_format.test_humidity_cuts_and_humidity_down_only_forwards`; reverted on the copy.
mutation (QA, AC2): `Formatter.Percent` asks `Scaled` to cut (`Scaled(value, 1, 1)`) -> red `test_humidity_one_format.test_no_other_format_asks_scaled_to_cut`; reverted on the copy.
mutation (QA, AC1): `Formatter.Humidity` back to half up (`Scaled(text, 0)`) -> red `test_humidity_cuts_and_humidity_down_only_forwards` and `test_no_other_format_asks_scaled_to_cut`; reverted on the copy.
- QA review of the rest: every other AC and matrix row already has a pinning test with a recorded red mutation (AC3 and the "no 96% anywhere" cells by place: formatter, tile and KPI, task check rows, issue text; AC2 on the stack by the `Scaled` mutation; AC4 by `test_readme_humidity`; the web case by the template mutation). The `peak` and recorded fixtures of `humidity-tile.spec.ts` already carry a text that differs from the value (92% for 92.5, 71% for 71.4), so no further web case is needed. AC5 (DW-423) is document evidence (AD-15, `EXPERIENCE.md` L334, UX-DR151); no python test reads `_bmad-output`, so no test pins those lines (not added: they are planning text, outside the release tree).

**Code review (cr-1):** run on the throwaway stack `s152c` (from a release tree of the patched working tree), one class per session: `IssueTextTest` 7/7, `FormatterTest` 14/14 and `HumidityFigureScopeTest` 1/1 passed before the mutations. The stack mutations went through the class dictionary on `s152c` only, and the stack was then taken down. The working tree was never changed for them. The web and Python mutations were applied to the working tree, restored by copy and checked byte-identical.

mutation (cr-1, issue text "fails on 96"): `Formatter.Humidity` back to half up (`Scaled(text, 0)`), on `s152c` -> red `IssueTextTest.TestTheHighestIsWrittenRoundedDownAsTheScreenShowsIt` ("95.6 reads up to 95 percent" and "it never reads 96": the text read "up to 96 percent"); the stack was taken down.
mutation (cr-1, AC2 shares): `ShareFigure` floors (`((2000 * part) + whole) \ (2 * whole)` to `(1000 * part) \ whole`), on `s152c` -> red `FormatterTest.TestHumidityIsWholePercent` ("a share figure still rounds half up (6.25 reads 6.3%)"), `TestShareHasOneDecimalAndItsCounts` and `TestAShareFigureHasTheShareAndItsRawValue`; the stack was taken down.
mutation (cr-1, web): `humidity-reading.component.html` floors the value itself (`{{ live.humidity.value.split('.')[0] + '%' }}`) -> red `humidity-tile.spec.ts` "shows the live and peak texts exactly as the server sent them, whatever their values" (the case with text `95%` for 95.6 stays green under it); restored by copy.
mutation (cr-1, README check message): `ci/readme.py` `shown_as` always empty -> red `test_readme_humidity.test_a_fractional_highest_stated_rounded_up_fails_naming_the_marker` (the FAIL line no longer names "95% rounded down"); restored by copy.

**Rework 1 (`[Smoke]`, fresh-environment check):** one throwaway stack at a time, each class in its own session, as `ci/tier.sh` runs them.

- Baseline `5cf12268` (stack `b152`): FormatterTest 14/14, HumidityTest 15/15, HumidityTaskCheckTest 11/11, IssueTextTest 6/6 and the old HumidityFigureScopeTest 1/1 pass, then the first `ConfirmTest` run fails `TestAFailureInTheMiddleOfThePlanPutsEveryRowBackAndKeepsTheFailedEntry` ("the state version moved"). Three later runs of `ConfirmTest` on that stack, one after `HumidityTest` and one after `HumidityFigureScopeTest`, pass. So this story's change does not cause it.
- This tree without the fix (stack `r152`, same order): the first `ConfirmTest` run fails 2 assertions ("the state version moved" in that test, "and the state version did not move" in `TestAPressIdThatNamesNoRecordFailsAndNothingIsWritten`). A sampler job on the stack that logged the change number and every message header showed the cause.
- Cause: the first recompute that runs with step 2a on writes the candidate of every real job plug-in of the install (`pack-first-list__all`, Story 15.1, which the baseline holds). The reconciles after it write that record's `issueUid` and then its `listedAt` a few seconds later (`Flow/Reconcile.cls`: `changed` is 1 for each), and each write moves the state version by one. On a fresh stack that happens inside the first tests of `ConfirmTest`, while they count the version to the unit. Once the record is listed (a second run, or any class that did it) nothing moves. It is a first-run, state-order dependence of `ConfirmTest` and not a Python bridge effect (DW-483's recorded cause is wrong) and not caused by the 95.6 test, which sends its feed command and finishes its own settle before it returns.
- Fix (test-owned state, baseline shows the class is itself order-dependent, so `ConfirmTest` is edited): `Test/Flow/ConfirmTest.cls` `OnBeforeAllTests` calls the new `Rest()`, which sends one `Flow.Recompute` and then one `Flow.Reconcile` a second (up to 60) until `Waiting()` finds no head object (`AfterInstall.HeadObjects`) holding a record that `Reconcile.WaitingCondition` names (counted with `AfterInstall.CountRows`, the way `Reconciler.Waits` does), and fails the class with an error status if a head table cannot be read or one still waits after 60 polls. The first form of `Waiting()` (two literal tables) was replaced in the review pass; the runs below were repeated on the patched class. Nothing is edited in `src/OcuDocket/Flow/**`, the engine or `contract/**`. Slot D compiles it clean.
- Fresh stack `r152` with the fix, forward: FormatterTest 14/14, HumidityTest 15/15, HumidityTaskCheckTest 11/11, IssueTextTest 7/7, HumidityFigureScopeTest 1/1, then `ConfirmTest` 19/19 (the first run on the stack). Same stack, reversed: `ConfirmTest` 19/19, HumidityFigureScopeTest 1/1, IssueTextTest 7/7, HumidityTaskCheckTest 11/11, HumidityTest 15/15, FormatterTest 14/14, then `ConfirmTest` 19/19. Stacks `b152` and `r152` were taken down; `docker compose ls -a | grep ocd-epic-15` shows none.
- F-14: `ci/tests/python-unit.test.sh` rc=0 (909 tests) and `ci/static-checks.sh` rc=0.

- Patched class on a fresh stack `r152`: `ConfirmTest` as the first class run, 19/19 (all passed). `ci/tests/python-unit.test.sh` rc=0 and `ci/static-checks.sh` rc=0 after the patch. Slot D compiles the class clean. The five classes and the reversed order were run on the first form; the patch changes only how `Waiting()` counts.

mutation (rework 1, ConfirmTest): the `Rest()` call removed from `OnBeforeAllTests` (this tree as it stood before the fix) on a fresh stack, after the five classes -> red `ConfirmTest` (2 failed assertions, the state version moved by more than the test expects); with the call back, 19/19 on a fresh stack; reverted.
mutation (rework 1, review, `Waiting()`): `Waiting()` answers 0 at once (`Quit 0` first), on a fresh stack `m152`, `ConfirmTest` first -> stays green, 19/19: one recompute and one reconcile were enough on that stack, so the polling loop is a margin that the runs did not need; the pin is the `Rest()` call mutation above. Reverted by copy, tree byte-identical; `m152` taken down.

**Code review (cr-2):** one throwaway stack `s152r`, each class in its own session.
- From HEAD `1dc32df9`: `ApproveTest` (first: it ran the stack's first step 2a recompute and listed `pack-first-list__all`, 0 failed), then FormatterTest, HumidityTest, HumidityTaskCheckTest, IssueTextTest and HumidityFigureScopeTest, then `ConfirmTest` 19/19.
- Reversed on the same stack: those five in reverse, then `ConfirmTest` 19/19.
- After the cr-2 patches, `ci/stack.sh reload` (the post-install copy put back; `SC_Data.OcuCandidate` did not exist yet), then `ConfirmTest` first: 19/19, with `pack-first-list__all` listed by `Rest()`.
- Slot D compiles the patched class clean. F-14: `ci/tests/python-unit.test.sh` rc=0 (909 tests) and `ci/static-checks.sh` rc=0.
- `s152r` was taken down; `docker compose ls -a | grep ocd-epic-15` shows none.

mutation (cr-2, ConfirmTest): the `Rest()` call removed from `OnBeforeAllTests` on the stack only (class dictionary of `s152r` after a second `reload`; the working tree was not changed), `ConfirmTest` first -> stayed green, 19/19. The install's candidate was written at 22:29:45Z and listed at 22:30:16Z, after the early version-counting tests had run. The red without the fix depends on when the product raises the issue: observed red by the rework's run after the five classes, the lead's fresh check and cr-1's `s152c` run, and green in this one. With the fix, every recorded run is green, and `Rest()` lists the record before the first test.

## Auto Run Result

Status: done
Blocking condition: none

Implemented as specified. Verified: slot D compiles clean; `ci/signature.py`, `catalogs.py`, `readme.py`, `layers.py`, `static-checks.sh`, `readme.test.sh`, `signature.test.sh` pass; python unit tests 906 pass; web `ng test` 796 pass; on `s152` FormatterTest (14), HumidityFigureScopeTest (1), HumidityTest (15), HumidityTaskCheckTest (11), ShapeTest (31), IssueTextTest (7) all pass; after the review patches (below) tier 2 (86 classes, 839 methods, 14 scripts) rc=0 and tier 3 (11 classes, 72 methods, 4 scripts, run with `OCD_STACK_CAP=8` after a first run whose two install scripts were refused for the stack cap) rc=0; `ci/tests/web.test.sh` rc=0. Every planned mutation went red and was reverted (see Verification).

Review pass: 29 findings, high 0, medium 0, low 21, false 8; six patched (doc and stale-comment rewording, an unused variable, the sentinel fact text in `TestTheHighestRowIsRoundedDown`, and three mutation lines), none deferred, the rest rejected with the reasons in the Review Triage Log. Follow-up review: not recommended.

Residual risk, `Test.Flow.ConfirmTest` and tier 2: the implement pass's first tier 2 run and the review pass's first tier 2 run each failed this one class, and a second run of each passed. Cause, reproduced on a stack: in one session, any class that loads the Python bridge before `ConfirmTest` makes it fail with "The Python packages were copied after this process loaded them" (`HumidityTest`, whose only change here is one formatter call, does it; so does `HumidityFigureScopeTest`). The class passes alone. This cause was wrong: see Verification, Rework 1 (the first real-job candidate's listing moves the state version during the class's first run; fixed in `ConfirmTest.Rest()`).

The issue text (lead ruling) is built as `IssueKpiDeclaration.Shown` / `ShownOf` with the override in `StormWarningKpi`; pinned by `IssueTextTest.TestTheHighestIsWrittenRoundedDownAsTheScreenShowsIt`.

DW-423 closing evidence: the AC3 test `OcuDocket.Test.Api.HumidityFigureScopeTest.TestOneStoredHumidityReadsTheSameEverywhere` passes (a stored 95.6 reads 95% with value 95.6 in /v1/humidity live and peak, the warning's title and highest fact, the tile, task check 3's live reading and highest row and its README answer; no body holds 96%). The decision lines already read "rounded down everywhere": `ARCHITECTURE-SPINE.md` L331 (AD-15), `EXPERIENCE.md` L334 and `epics.md` L689 (UX-DR151). Nothing in them was edited.

Rework 1 pass (`[Smoke]`): the cause is not this story. The baseline `5cf12268` fails `ConfirmTest` the same way on its first run on a fresh stack: the first recompute with step 2a on writes the candidate of every job plug-in the install holds, and the reconciles that list it move the state version inside the class's first tests. Fix: `ConfirmTest.Rest()` (called from `OnBeforeAllTests`) brings every head object's waiting records to rest first. Files: `src/OcuDocket/Test/Flow/ConfirmTest.cls` (a footprint extension, Epic 10's class, test-owned state only). Review pass: 21 findings, high 0, medium 0, low 19, false 2; 8 patched (reuse of `HeadObjects` and `WaitingCondition`, unreadable table fails the class, message, class doc), the rest rejected with reasons in the Review Triage Log; none deferred. Follow-up review: not recommended. Verification: `ConfirmTest` 19/19 as the first class on a fresh stack with the patched code, `python-unit.test.sh` rc=0, `static-checks.sh` rc=0, stacks `b152`, `r152` and `m152` down. Residual risk: DW-483 records a wrong cause and should be corrected by the lead; any class that adds a real job plug-in candidate and counts the state version can need the same rest; the frontmatter `deferred:` item now carries the corrected cause.
