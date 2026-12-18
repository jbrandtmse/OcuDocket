---
title: 'Story 16.4: Refuse any minimum days other than 21, 14, 7 and 0'
type: 'feature'
created: '2026-12-09'
status: 'done'
baseline_revision: '43f6bbf9a9fe46ac7164144a3a0f56dbc7021439'
baseline_commit: '43f6bbf9a9fe46ac7164144a3a0f56dbc7021439'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-16-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** `PUT /v1/settings/minimum-days` and the command `OcuDocket.Flow.MinimumDays` accept any whole number of 0 or more (`MinimumDays.Valid`), but the Settings view offers only 21, 14, 7 and 0. A stored 10 leaves Sam's screen with no current segment and no way back. Owner answer U-150 (retro A-2) narrows the stored setting to the four values; ruling U-153 limits that to the stored setting only.

**Approach:** Narrow the one rule, `MinimumDays.Valid`, to 21, 14, 7 and 0. The area and the command already call it, so both refuse every other value with the existing 400 `invalid-minimum-days`, before any press record, command or write. Change the existing catalog sentence `common.error.invalid-minimum-days` so that it names the four. Leave the lots call as it is, and pin that it is unchanged.

## Boundaries & Constraints

**Always:**
- One validation path: `MinimumDays.Valid` stays the only rule, and the area (old and new value) and the command (new value) call it (Rule 2; Story 16.2 Task "the rule is stated once").
- The refusal is the existing 400 `invalid-minimum-days`. The area refuses before `Press.Run`: no press record, no command sent, no write, the state version, the stored value and the cubes as they were. The command refuses with `Refuse("invalid-minimum-days")` after `PressOf` and the changes-stopped check, as it does today.
- The message comes from the catalog (AD-15) through the one writer `OcuDocket.Api.ErrorWriter`. It is plain US English and ASCII.
- A change to 21, 14, 7 or 0 behaves exactly as Story 16.2 states. The order of the area's checks is unchanged: changes stopped, body, `Valid`, equal values.
- Tests that change the minimum days run on ONE throwaway stack, `e164`, never on slot E. Slot E (`ocudocket-slot-e`, namespace `SC`) is for load and compile only.
- Constant SQL only (U-130). No new SQL statement is planned.

**Never:**
- Edit the lots call or what pins it: `src/OcuDocket/Api/Lots.cls`, `python/ocudocket_io/next_expiring.py`, `contract/lots.json`, `docs/readme/52-lots.md`, or the `expected/supplied/2026-12-14/step-1-engine.json` value 41 (U-153).
- Edit any contract file. That includes no `enum` and no other change to `contract/settings.json`, and no change to `contract/codes.json` (U-153).
- Edit any Flow class other than `src/OcuDocket/Flow/MinimumDays.cls`, any engine module, a contended path, or a held class. Do not edit a screen file (`web/**`); Story 16.3's view already marks the served `current` choice.
- Edit `ShippingRuleCase.cls`, `ShippingRuleTest.cls` or `RecomputeTest.cls` (Epic 12 edits them too).
- Add a second refusal path, a new error code or a per-call message mechanism.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Accepted values | PUT `{oldValue: <stored>, newValue: <one of 21, 14, 7, 0>}`, different from the stored value | As Story 16.2: 200 applied, the entry, the version and the figures. A later GET `/v1/settings` marks exactly that value `current: true` | As 16.2 |
| Whole number outside the four (API) | Stored 21, PUT `{"oldValue":21,"newValue":10}` (also 30, 1, 9999) | 400 `{code:"invalid-minimum-days", message:<the sentence below>}`. No press record and no `OcuDocket.Flow.MinimumDays` message sent. No entry, the version as it was, the setting still "21", the shippable-stock KPI as it was | Coded refusal |
| Old value outside the four | PUT `{"oldValue":10,"newValue":14}` | 400 `invalid-minimum-days`, nothing written (Decided in-stage 2) | Coded refusal |
| Equal values outside the four | PUT `{"oldValue":10,"newValue":10}` | 400 `invalid-minimum-days`. `Valid` comes before the equal-values check, as today | Coded refusal |
| Existing bad values | Fraction, -1, 9999999, null, string, equal 21/21 | Unchanged from 16.2: `invalid-minimum-days` or `invalid-request` | Coded refusal |
| Command reached another way | A press record, then `MinimumDays` with `NewValue` 10 (also 30, 1) sent through the gate | Outcome refused `invalid-minimum-days`, changed 0. No entry, the version and the setting as they were, the KPI as it was, the press not counted, the record ended refused | Coded refusal |
| Lots what-if (U-153) | `GET /v1/lots/next-expiring?part=<found part>&minimumDays=10` | 200, validates against `getNextExpiringLot`, `data.minimumDays` is 10. The existing 41 case still answers its figures | None expected |
| Date bound kept | As-of or horizon so late that the date plus one of the four values passes 9999-12-31 | `Valid` is false for that value (Decided in-stage 3) | Coded refusal |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/MinimumDays.cls` -- the command (Story 16.2, this epic's own; editing it is granted). `Run` :46: `PressOf`, then changes stopped :51, then `Valid(NewValue)` :52 → `Refuse("invalid-minimum-days")`, then not-open :53. `Valid` :104-118 holds the rule: the `$Match` whole-number check :108, then the date bound from the later of `context.AsOf` and `context.Horizon` against `LastDay` (9999-12-31) :109-117. The class doc :8-11 and the `Valid` doc :104-105 describe the old domain.
- `src/OcuDocket/Api/Settings.cls` -- the area (epic footprint). `ChangeMinimumDays` :120-131: changes stopped :122, body shape :123-125, `Valid(old)` and `Valid(new)` :128 → `invalid-minimum-days`, equal values :129, then `Pressed` :135 (`Press.Run`). The class doc :11-14 says "a value that is not minimum days the engine can work with". No logic change is needed here.
- `src/OcuDocket/Text/Common.cls:17` -- `common.error.invalid-minimum-days` "The minimum days must be a whole number, 0 or more." The lots call serves the same key for its own 400. Nothing else quotes the sentence: no README part, contract, web spec or test.
- `src/OcuDocket/Api/ErrorWriter.cls:28-51` -- `Write(code)` renders `common.error.<code>`. One message per code is the spine's "Errors on the wire" convention.
- `python/ocudocket/engine/figures_2a.py:119` (read-only) -- `MINIMUM_DAYS = (21, 14, 7, 0)`, the order of the choices that `GET /v1/settings` serves (`ocudocket_io.minimum_days.choices`).
- `src/OcuDocket/Test/Api/SettingsAreaTest.cls` -- tier 2, through `Call` :149 (`Capture.Dispatch`) and `Presses` :157. `TestTheMinimumDaysHoldItsFourChoicesFromTheEngine` :248 asserts the days "21:1,14:0,7:0,0:0" :259. `TestTheChangeRefusesAStoppedInstanceAndEveryBadBodyAndWritesNoPressRecord` :323-360 has the `cases` list :326-340, and asserts no press record per case and no version or entry move at the end. It asserts no message and no KPI.
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` -- tier 2. Helpers: `Minimum` :211, `Put` :219 (executor plan plus a recompute), `Units` :228 (the shippable-stock KPI raw value), `Press` :242 (the record the area writes), `CommandOf` :248, `Send`, `AssertRefused` :303-312 (outcome, no entry, version, setting, not counted). `OnAfterOneTest` puts 21 back, and `OnAfterAllTests` clears the shipping rule decision that presses at 21 raised (`ShippingRuleCase.ClearDecision`, called, not edited). Tests:
  - `TestAnInvalidNewValueIsRefusedAndWritesNothing` :413-426 (-1, 9999999, `Valid` of 0, "" and "1.5");
  - `TestTheLastValidValueReachesTheLastDateFromTheLaterOfTheAsOfDateAndTheHorizon` :431-448, which asserts `Valid` true for values near 2.9 million. It MUST change (see Tasks);
  - `TestTheAreaWritesThePressRecordWithTheOldValueAndTheStatedEffect` :507, the in-process PUT pattern.
- `src/OcuDocket/Test/Flow/ChangesTest.cls` -- `LastHeader()` and `SentSince(base, class)` :640 count the messages of a class sent after a mark (call, do not edit).
- `ci/tier2/settings.test.sh` -- header :21-23 (step 4). `put` :143, `field` :146, `validate` :137, `kpi_units` :240. The step 4 loop :349-360 holds tagged cases `tag|body|code` and then checks the version :361-362. Read catalog texts as `shippable-stock.test.sh:102` does: `python3 -I "$root/ci/catalogs.py" dump "$root"`.
- `ci/tier2/lots.test.sh` -- (c) every expected case :302-316 already calls the 2026-12-14 `none` case with `minimumDays=41` at 200. (d) the errors :319-330. Helpers `call` :98 and `validate` :121. `$found_part` comes from `cases`.
- Other minimum-days writers searched across `src/OcuDocket/Test`, `ci/tier2`, `ci/tier3`, `ci/install-tier`, `web/browser`, `web/components` and `web/src`. Every PUT or command they send is 21 ↔ 14 or 21 → 7 (stale):
  - `ci/tier3/minimum-days.test.sh` :80 and `Test/Tier3/Flow/MinimumDaysFlowTest.cls`;
  - `web/browser/settings.spec.ts` :80-105;
  - `settings.test.sh` :278, :343, :368;
  - `MinimumDaysTest` (`Press`/`CommandOf` with 21, 14 and 7).

  The fixtures write the setting directly through the data API, so this story does not refuse them, and they use only values in the four: `CandidateKpiFixture.HoldMinimum` (14, `HeldMinimum` :824), `ShippingRuleCase.SetMinimum` (21 and 14), `ci/install-tier/ipm.sh:540` and `adapter.sh:191` (14). `KpiFixture` writes no value. `OnTimeTest.cls:351` builds an in-memory context with "99", which is not a write. So no existing test sends a value outside the four as a valid change.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/MinimumDays.cls` -- add `Parameter Values = "21,14,7,0";` (doc: the four values of the setting, in the engine's `figures_2a.MINIMUM_DAYS` order; a test pins them equal). In `Valid`, after the `$Match` check, quit 0 unless the value is one of `..#Values` (compare as integers, so "07" and "14.0" are refused by the `$Match` first). Keep the date bound. Rewrite the class doc's step 1 and `Valid`'s doc to say "one of 21, 14, 7 and 0, whose cutoff the engine can work with". `Run` is unchanged.
- `src/OcuDocket/Api/Settings.cls` -- doc comment only: the area refuses "a value that is not 21, 14, 7 or 0 (or that the engine's cutoff cannot take)". No code change.
- `src/OcuDocket/Text/Common.cls` -- `common.error.invalid-minimum-days` becomes the sentence in Design Notes 1, word for word.
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`:
  - `TestAnInvalidNewValueIsRefusedAndWritesNothing`: add 10, 30 and 1 through `Press` + `CommandOf` + `Send`. Each is refused `invalid-minimum-days` via `AssertRefused`, plus `Units()` unchanged (the cubes) and the press record ended refused. Add `Valid` true for each of 21, 14, 7 and 0 and false for 10, 30, 1, 22 and "07".
  - Rewrite `TestTheLastValidValueReachesTheLastDateFromTheLaterOfTheAsOfDateAndTheHorizon` to keep pinning the date bound with values in the four. Example: as-of 9999-12-17 with no horizon makes 14 valid and 21 not; a horizon of 9999-12-24 after an as-of of 2026-12-11 makes 7 valid and 14 not; a horizon before the as-of leaves the as-of as the start; a horizon that is not a date refuses 21. Rename it to fit, and list the change in Design Notes.
  - NEW `TestEveryValueTheApiAcceptsIsListedAsTheCurrentChoice` (AC 4). Through `Capture.Dispatch`, PUT 21→7, then 7→0, then 0→21. After each, the answer is 200 applied, and GET `/v1/settings` lists exactly one choice with `current: true`, the new value. The class's own cleanup puts 21 back.
  - Header doc: add the new cases.
- `src/OcuDocket/Test/Api/SettingsAreaTest.cls`:
  - In the refusal test, add cases "a whole number outside the four" `{"oldValue":21,"newValue":10}`, and the same with 30, 1 and 9999, plus "an old value outside the four" `{"oldValue":10,"newValue":14}` and "equal values outside the four" `{"oldValue":10,"newValue":10}`, all 400 `invalid-minimum-days`.
  - For the four new-value cases, also assert:
    - the message equals `Renderer.Render("common.error.invalid-minimum-days")`;
    - no `OcuDocket.Flow.MinimumDays` message was sent (`ChangesTest.SentSince(LastHeader before, "OcuDocket.Flow.MinimumDays") = 0`);
    - the setting still reads "21" (`MinimumDaysTest.Minimum`);
    - the KPI raw value is unchanged (`MinimumDaysTest.Units`).
  - In `TestTheMinimumDaysHoldItsFourChoicesFromTheEngine`, assert that the served choices' days, joined, equal `MinimumDays.#Values`. Header doc updated.
- `ci/tier2/settings.test.sh`:
  - Step 4 (the stored value is 14 there): add the cases `{"oldValue":14,"newValue":10}`, `30`, `1` and `{"oldValue":10,"newValue":14}`, each 400 `invalid-minimum-days` and validated. For the new-value cases, the message equals the catalog's `common.error.invalid-minimum-days`.
  - After the loop, add to the existing version check that the KPI still reads the 14-day figure with "Minimum days: 14" (`kpi_units`) and that `GET /v1/settings` still marks 14 current.
  - Header updated.
- `ci/tier2/lots.test.sh` -- after (c), add one check (U-153 pin): `?part=$found_part&minimumDays=10` answers 200, validates against `getNextExpiringLot` 200, and `data.minimumDays` is 10. Header line (c) or (d) updated. Change nothing else in the script.

**Acceptance Criteria:**
- Given steps `0 1 2a` and the stored minimum days 21, when a caller PUTs a new value of 10, 30, 1 or 9999, then the answer is 400 `invalid-minimum-days` with the Design Notes 1 sentence. No press record is written and no command is sent. The decision log, the state version, the stored value and the shippable-stock KPI are as they were.
- Given a press record and the command `OcuDocket.Flow.MinimumDays` with `NewValue` 10, 30 or 1 sent through the gate, when the change item runs it, then it is refused `invalid-minimum-days` with changed 0. Nothing is logged or written, the version and the KPI stay, and the press is not counted.
- Given a change to 21, 14, 7 or 0 that rests on the stored value, when the API receives it, then it is applied exactly as in Story 16.2. Every existing `SettingsAreaTest`, `MinimumDaysTest`, `settings.test.sh` and `minimum-days.test.sh` (tier 3) check passes unchanged, apart from the date-bound test rewritten as listed.
- Given the lots call, when it is called with `minimumDays=10` (and the existing 41 case), then it answers 200 as before. No lots file or contract file changed.
- Given any change the API accepts, when `GET /v1/settings` is read, then exactly one choice is `current` and it is the stored value. The Settings view (Story 16.3) renders that flag as the current segment.

### Review Findings

Code review 1 (2026-12-09), full tier: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor. 24 raw findings (23 from the layers, plus 1 found on the throwaway stack `e164r`) became 12 entries (10 patch, 2 defer), and 7 were rejected.

- [x] [Review][Patch] (high, AD-22) The refusal test pins the catalog sentence word for word. AD-22 ("a test names a state, not its sentence, except for wording marked Fixed") and the Catalogs row forbid that. `common.error.invalid-minimum-days` is not in `ci/catalogs.py` FIXED, and it is under veto U-157. Fix: assert that the sentence names 21, 14, 7 and 0, in order. fix-risk low (one assertion). [src/OcuDocket/Test/Api/SettingsAreaTest.cls:360]
- [x] [Review][Patch] (medium) A JSON number that IRIS cannot hold (`1E400`, `-1E400`) answers 500 `internal`. Measured on `e164r`: `%GetTypeOf` says number, but `%Get` raises `<MAXNUMBER>`, outside any Try. Fix: read the two values in a Try. An unreadable number reaches `Valid` as "" and is refused `invalid-minimum-days`. Pin it in `SettingsAreaTest` and in step 4 of `settings.test.sh`. fix-risk low. [src/OcuDocket/Api/Settings.cls:127]
- [x] [Review][Patch] (medium, Rule 19) The refusal test's "the setting still reads 21" hard-codes the install default, and the class never sets the minimum days. A stack where an earlier class left another value fails it. Fix: read the baseline before the loop. fix-risk low. [src/OcuDocket/Test/Api/SettingsAreaTest.cls:372]
- [x] [Review][Patch] (low) The step 4 header misdescribes the cases. It says 1E400 "is not read", and its "as a number past the last date" has lost its subject. It omits 0.5, and it says only the new values get the sentence. [ci/tier2/settings.test.sh:22-30]
- [x] [Review][Patch] (low) The step 4 sentence check runs only for a hand-picked tag list, so -1, 7.5 and 9999999 skip it. Fix: key it on the expected code. [ci/tier2/settings.test.sh:370]
- [x] [Review][Patch] (low) Two re-wrapped doc comments each left a one-word line. [src/OcuDocket/Api/Settings.cls:15, src/OcuDocket/Test/Api/SettingsAreaTest.cls:11]
- [x] [Review][Patch] (low) The spellings test and the class header say `Valid` takes "only the plain spellings" of values that come "as numbers or as text". That reads as contradicting step 4b. In fact the refused spellings are text given to `Valid`, and a JSON body's number reaches `Valid` as its value. [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:16,447]
- [x] [Review][Patch] (low) Step 4b reads only the current flag and the KPI line. Fix: back at 14, compare the whole KPI with the 14-day figure. The applied path does not depend on the value (`Run` is unchanged), and Story 16.2's tests pin the figures and the entry. [ci/tier2/settings.test.sh:405]
- [x] [Review][Patch] (low, Rule 14) Comments narrate history ("(QA, Story 16.4)"). [ci/tier2/settings.test.sh:23,28,384; src/OcuDocket/Test/Flow/MinimumDaysTest.cls:447]
- [x] [Review][Patch] (medium, Rule 19; found at runtime) The refusal test asserts that the shippable stock can be read, but the class runs no step 2a declarations. On a fresh step-0 stack, `KpiGate.Read("OcuShippableUnits")` answers `not-found` and `Units()` is "?", so the test went red. In a tier 2 run it depends on the 16 classes before it. Fix: when the KPI is not declared, log it and leave the comparison to `settings.test.sh` step 4 and `MinimumDaysTest`, which declare it. The comparison still runs whenever the KPI can be read. Run first on the fresh `e164r`, the class passes 5 of 5. fix-risk low. [src/OcuDocket/Test/Api/SettingsAreaTest.cls:359]
- [x] [Review][Defer] (low) The lots half of the sentence ("takes any whole number of 0 or more") is untrue for the lots call's own cutoff refusals: `asOf=9999-12-31&minimumDays=1`, and a default 21 past the last date (DW-138). [src/OcuDocket/Text/Common.cls:17] — deferred: spec-bound (Decided in-stage 1 word for word, veto U-157). DW-511 `by-design`. Wording for the veto: drop "any".
- [x] [Review][Defer] (low) A stored value outside the four cannot be changed through the API, because the old value is refused. Only a write around AD-11 can store one, such as the data API or a test probe. [src/OcuDocket/Api/Settings.cls:129] — deferred: spec-bound (Decided in-stage 2, I/O row "Old value outside the four"). A reset returns 21 (AD-12). DW-512 `by-design`.

Rejected:
- false (edge-case-hunter): "the walk test's `answer.data.outcome` on a refused answer advances `was`, so later presses rest on a wrong value". Wrong: an `<INVALID OREF>` ends the test method, which is red, and nothing advances.
- low (edge-case-hunter): commit 6abd96ed says "the lots call is unchanged", but its 400 message changed. Decided in-stage 1 records that change, and a commit message is not rewritten.
- low (acceptance-auditor): the spec's own records are stale (12 against 13 Test methods, the files-changed list, Design Notes 5's old test name). The fix would edit the spec under review, and QA's note records the 13 methods.
- low (verification-gap): the ACs are numbered two ways (AC 4 against AC 5). The fix would edit the spec under review.
- low (acceptance-auditor): `ChangesTest.TestASettingIsSeenAfterAReloadAndNotBefore` stores 15 through its own probe command. That is test-only state on a throwaway stack, put back by its `OnAfterAllTests`. A later class would fail loudly, never pass falsely. The class is outside this story.
- low (acceptance-auditor): `contract/codes.json:33` still describes the old domain. It is kept under U-153 (Lead notes).
- low (verification-gap): the date-bound rewrite's mutation is inferred, not observed. It pins no AC (it is the Matrix row of Decided 3), and the test fails when the bound is removed (21 at 9999-12-17) or loosened by one day (14 at 9999-12-18; 7 with the horizon at 9999-12-25).

## Spec Change Log

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 19 findings — high 0, medium 1, low 10, false 8, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: generated web strings hold the old sentence — `web/src/generated/` is gitignored and written by `web/tools/generate.mjs` at build and test time; regenerated here, nothing tracked is stale.
  - `[low]` `[reject]` Blind: contract/codes.json and the changeMinimumDays schema still describe the old rule — ruled by U-150/U-153 (no contract edit); recorded under Lead notes.
  - `[low]` `[reject]` Blind and Edge and Verification-gap: the shared sentence names the lots call and no test pins the lots message — Decided in-stage 1 (veto item for the lead); a per-call message is a new mechanism the intent forbids.
  - `[low]` `[reject]` Blind: the "past the last date" 9999999 case is now refused by the four-value check — only its label is loose; the bound is pinned in `MinimumDaysTest` with a built context.
  - `[low]` `[reject]` Blind and Edge: Values is a second list beside figures_2a.MINIMUM_DAYS — Decided in-stage (Rule 2 note); pinned equal to the served choices by `SettingsAreaTest`.
  - `[false]` `[reject]` Blind and Edge: the walk test hard-codes 21 and skips Quiet and a status check — it fails loudly when the setting is not 21, and the same press-then-read pattern is used by the class's other tests; passes forward and in `OnAfterOneTest` order on e164.
  - `[low]` `[patch]` Blind: doc comments run long — the edited doc lines of `MinimumDays.cls`, `Settings.cls`, `SettingsAreaTest.cls` and `MinimumDaysTest.cls` re-wrapped.
  - `[low]` `[reject]` Edge: a stored value outside the four cannot be changed through the API — Decided in-stage 2: the API and the command only write the four and a reset returns 21.
  - `[false]` `[reject]` Edge: no ClearDecision after the walk test — the class's `OnAfterAllTests` clears the shipping rule decision, as `TestAChangeTo14` relies on.
  - `[low]` `[patch]` Edge: the old-value-outside-four cases do not assert setting and KPI — flagged both cases in `SettingsAreaTest`.
  - `[false]` `[reject]` Edge: the settings.test.sh sentence check is skipped when the dump fails — when the dump fails `refusal` is "?" and the check fails, it is not skipped.
  - `[false]` `[reject]` Edge: the command's old-value path with 10 is untested — `TestAStaleOldValueIsRefusedNotOpenAndWritesNothing` covers the not-open path; `Run` checks only the new value by design.
  - `[false]` `[reject]` Edge: the walk test relies on cleanup for the state version — `OnAfterOneTest` puts 21 back through the executor and settles.
  - `[medium]` `[patch]` Verification-gap: `Units()` can read "?" on both sides — added `AssertNotEquals(units, "?")` in `SettingsAreaTest` and `MinimumDaysTest`; both pass on e164.
  - `[low]` `[patch]` Verification-gap: the date bound is pinned from one side — added as-of 9999-12-18 with 14 and horizon 9999-12-25 with 7, both refused.
  - `[low]` `[reject]` Verification-gap: the settings.test.sh sentence check compares the wire with its own catalog source — the literal sentence assertion in `SettingsAreaTest` pins the text.
  - `[low]` `[reject]` Verification-gap: no observed-red for the settings.test.sh step 4 cases — the script restores the stack at step 0, so a loaded mutation does not survive it (observed: rc=0 with the mutation loaded); the same HTTP refusals are pinned red by `SettingsAreaTest` under the same mutation.
  - `[false]` `[reject]` Verification-gap: walk test depends on run order for the 21 start — it fails loudly, never passes falsely.
  - `[false]` `[reject]` Intent audit: readings A to E enumerated, no divergence that needs work — descriptive only; lots message and the in-process surface are covered by the rows above.

## Design Notes

**Rulings:**
- U-150 (owner, Epic 16 retrospective A-2, relayed by the Contest Planner): the minimum days take only 21, 14, 7 and 0, the four the screen offers. The command and the API refuse any other value with a plain message naming the four.
- U-153 (orchestrator scope ruling, veto window, kept by the owner): the ruling covers ONLY the stored setting. Refuse through `MinimumDays` and `PUT /v1/settings/minimum-days` with the EXISTING 400 `invalid-minimum-days`. Leave the lots what-if `minimumDays` (`Api/Lots.cls`, `contract/lots.json`, `docs/readme/52-lots.md:24`, the `expected/` value 41) unchanged, and make no edit to `contract/settings.json`.

**ADs:** AD-10 (one command at a time; a press the API refuses before the helper leaves no record), AD-11 (only the executor writes the setting), AD-12 (a reset returns 21), AD-14 (contract unchanged), AD-15 (the sentence is the catalog's), AD-22 (tests on a throwaway stack), AD-4 (the four values' owner is the engine's `MINIMUM_DAYS`). Conventions rows: Errors on the wire, Settings, Catalogs, Commands and presses. No AC contradicts an AD.

**Extend, don't copy (Rule 2):**
- The narrowing extends `MinimumDays.Valid`, the one rule the area and the command already share. There is no new check.
- `Parameter Values` mirrors `figures_2a.MINIMUM_DAYS`, because `Valid` runs in the area before any press, where a bridge call to read the tuple would be a second, heavier path. `SettingsAreaTest` pins the two equal through the served choices.
- The new tests extend the existing classes and their helpers (`AssertRefused`, `Call`, `Presses`, `Units`, `SentSince`).

**Decided in-stage:**
1. **The refusal sentence.** `common.error.invalid-minimum-days` becomes: "Those minimum days cannot be used. The minimum days setting takes 21, 14, 7 or 0. The next-expiring lot call takes any whole number of 0 or more." The one writer serves one message per code ("Errors on the wire"), and the lots call serves the same key, so the sentence must stay true for both calls. It says what happened, then what each call takes. The lots call's status, code and answers to valid values are unchanged (U-153). Only its 400 message text changes; no file or test quotes the old text. The alternative, a per-call message key in `ErrorWriter`, would be a new mechanism and a spine convention change, so it was not chosen. **Veto item for the lead:** this is public API text that is in no UX or PRD document.
2. **The old value.** An `oldValue` outside the four is refused `invalid-minimum-days` before any press record, because `Valid` keeps covering both values (Story 16.2, Decided 12). Once this story ships, the stored value can only be one of the four: the API and the command write only those, and a reset returns 21 (AD-12). So such an old value is always stale. Today it would reach the command and be refused `not-open` with a refused press record; refusing it earlier writes nothing. The test fixtures that write the setting directly use only 21 and 14.
3. **The date bound stays.** `Valid` still refuses a value whose cutoff would pass 9999-12-31, so the engine never meets a cutoff it cannot take. Only the bound test's values change, to values in the four.
4. **AC 4 is pinned at the API.** The view renders the served `current` flag, which Story 16.3 pinned, and the browser journey `web/browser/settings.spec.ts` covers 21 and 14. This story changes no screen file. The new test walks the two values no test pressed before (7 and 0) through the API and back to 21.
5. **Existing tests changed:** only `MinimumDaysTest.TestTheLastValidValueReachesTheLastDateFromTheLaterOfTheAsOfDateAndTheHorizon` (values near 2.9 million become values in the four). No existing test PUTs or commands a value outside the four as a valid change: the sweep is in the Code Map.

**Lead notes:**
- `contract/codes.json:33` describes `invalid-minimum-days` as "A minimum days that is not a whole number of 0 or more". The settings call now also uses the code for whole numbers outside the four. The description is not validated against behavior. It is left unchanged under U-153 and this story's no-contract-edit rule. The lead may route a wording change to a contract story.
- Rule 20 (spine): add to the "Settings" Conventions row "the minimum days take only 21, 14, 7 and 0 (`MinimumDays.Valid`, U-150)". Add to "Errors on the wire" "`invalid-minimum-days` also answers a change of the minimum days to a value other than 21, 14, 7 and 0". Run `ci/tests/addendum.test.sh` first.
- Related: DW-457 (terminal, wontfix-theoretical) named a large minimum days as its only real path through the settings. This story removes that path. No disposition is changed here.

**Footprint extensions (not contended, not held):** `src/OcuDocket/Text/Common.cls` (one entry), `ci/tier2/lots.test.sh` (one additive check). `src/OcuDocket/Flow/MinimumDays.cls` is this epic's own and granted by the prompt.

**Integration ACs:** the change area (`PUT /v1/settings/minimum-days`) and the change item (`OcuDocket Changes`) consume the narrowed `Valid` and produce the 400 and the refused outcome, observed over HTTP and through the gate. `GET /v1/settings` serves the current flag that the Settings view reads.

**Consumes:** Story 16.2's `Valid`, area, command and tests; the `ErrorWriter` and the `Common` catalog; `figures_2a.MINIMUM_DAYS`.

**Consumed-by:** Story 16.3's Settings view (always has a current segment); the MCP server's settings tool, when it is planned.

**Ledger inbox:** none for this story.

## Verification

**Setup:**
- `SCRATCH=<tmp>/claude-501/s/910604696282/scratchpad`; export `TMPDIR="$SCRATCH"` for every `ci/` call.
- Build the fresh tree `D`: `idx=$(mktemp -u "$SCRATCH/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$SCRATCH/ocd.XXXXXX")/ocd-164; bash ci/release-tree.sh --ref "$t" "$D"`.
- One test class or script per call, never two runner calls in one message, `timeout: 600000`. A session run is `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e164 SC`.
- A docker command that hangs (`docker ps` over 10 s): stop with `TOOLING: docker hang`. An HTTP 401 "OAuth token revoked": `TOOLING: api-401`.

**Commands:**
- (loop) Slot E: `iris_server_info` on `ocudocket-slot-e` reports 2026.1 and port 52865. Then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of every changed class. Expected: clean.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh && bash ci/static-checks.sh`. Expected: green.
- (loop) `bash ci/stack.sh up --name e164 --from "$D" > "$SCRATCH/e164.log" 2>&1; echo rc=$?`. This is a step 0 install, as `ci/tier.sh` starts its stacks; the tests switch their own steps on. If it refuses with "There is no place for a new stack", run that one call again with `OCD_STACK_CAP=8`. Expected: rc=0 and a `url=` line. A run past about 180 s moves to the background: wait for it, and never start a second stack.
- (loop) Session runs, one call each: `OcuDocket.Test.Api.SettingsAreaTest`, then `OcuDocket.Test.Flow.MinimumDaysTest`. Expected: every Test method passes, and the totals equal each class's Test count (5 and 12).
- (loop) `OCD_TIER_STACK=e164 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/settings.test.sh > "$SCRATCH/settings.log" 2>&1; echo rc=$?`. Expected: rc=0, `settings_fails=0`.
- (loop) The same variables with `bash ci/tier2/lots.test.sh > "$SCRATCH/lots.log" 2>&1; echo rc=$?`. Expected: rc=0, `lots_fails=0`.
- (loop) The same variables with `bash ci/tier3/minimum-days.test.sh > "$SCRATCH/t3.log" 2>&1; echo rc=$?`. Expected: rc=0, `minimum_days_fails=0`. This checks that the accepted values are unchanged.
- (loop) `bash ci/stack.sh down --name e164`. Expected: removed. Run it also after a failure, before returning.

The lead runs the full `ci/tier.sh 2` and `3` at integrate-forward, so there is no full-tier line here.

**Shared surfaces:**
- The catalog sentence `common.error.invalid-minimum-days`, which the lots call's 400 also serves.
- The value domain of `MinimumDays.Valid`, used by the area and the command.
- The decision log, the press records, the state version and the press counters, through the new walk test, which the class's cleanup puts back.

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on the throwaway stack `e164`, never on slot E.

**Mutations to record (Rule 19: apply as a scratchpad copy loaded into `e164`, observe red, load the original back, and confirm `git status --short` and `git diff --stat` are unchanged):**
- `Valid` without the four-value check → `SettingsAreaTest` (the 10, 30, 1 and 9999 cases), `MinimumDaysTest` (the 10, 30 and 1 command cases) and `settings.test.sh` (step 4) red. (AC 1, AC 2)
- The catalog sentence put back to the old text → the message assertions of `SettingsAreaTest` and `settings.test.sh` red. (AC 1, the message)
- `MinimumDays.Run` without its `Valid` line (the area still refuses) → `MinimumDaysTest` command cases red. (AC 2)
- `..#Values` without 0 → `TestEveryValueTheApiAcceptsIsListedAsTheCurrentChoice` red (7→0 refused) and the parity assertion red. (AC 3)
- `Api.Lots` refusing a `minimumDays` that `MinimumDays.Valid` refuses → the new `lots.test.sh` check red. (AC 4)
- `Api.Settings.Choices` marking `current` as `days = 21` → `TestEveryValueTheApiAcceptsIsListedAsTheCurrentChoice` red. (AC 5)

**Mutations observed on `e164` (Rule 19; each applied as a copy loaded into the stack, then the repository file loaded back and the setting put back to 21):**
- mutation: `MinimumDays.Valid` without the four-value line → red: `SettingsAreaTest.TestTheChangeRefusesAStoppedInstanceAndEveryBadBodyAndWritesNoPressRecord` (the 10 case: status, press record, message, no command, setting, KPI) and `MinimumDaysTest.TestAnInvalidNewValueIsRefusedAndWritesNothing` (the 10 case: refused, nothing logged, version, setting). (AC 1, AC 2)
- mutation: `MinimumDays.Run` without its `Valid` line (the area still refuses) → red: `MinimumDaysTest.TestAnInvalidNewValueIsRefusedAndWritesNothing`. (AC 2)
- mutation: the catalog sentence put back to the old text → red: `SettingsAreaTest.TestTheChangeRefusesAStoppedInstanceAndEveryBadBodyAndWritesNoPressRecord`, the assertion that the sentence names 21, 14, 7 and 0. Code review 1 observed this on `e164r`; the assertion replaced the literal sentence pin (AD-22). The comparison with `Renderer.Render` alone cannot go red, because both read the catalog. (AC 1, the message)
- mutation: `Settings.ChangeMinimumDays` reading the two values with no Try, as before code review 1 → red: `SettingsAreaTest.TestTheChangeRefusesAStoppedInstanceAndEveryBadBodyAndWritesNoPressRecord`, the cases "a new value too large to read" (`1E400`) and "an old value too large to read" (`-1E400`), which answer 500 `internal` (code review 1, on `e164r`). Over HTTP QA measured the same 500, and with the fix, step 4's `1E400` case in `settings.test.sh` answers 400 with the sentence. (AC 1; U-150 "refuse any other value with a plain message")
- mutation: `Parameter Values` without 0 → red: `MinimumDaysTest.TestEveryValueTheApiAcceptsIsListedAsTheCurrentChoice`, `MinimumDaysTest.TestAnInvalidNewValueIsRefusedAndWritesNothing` and `SettingsAreaTest.TestTheMinimumDaysHoldItsFourChoicesFromTheEngine` (the parity assertion). (AC 3)
- mutation: `Api.Lots.Answer` refusing a `minimumDays` that `MinimumDays.Valid` refuses → red: the new `lots.test.sh` check `(c) minimumDays=10` (and the existing 41 case). (AC 4)
- mutation: `MinimumDays.Valid` date bound loosened by up to six days → not applied; the new one-day-past cases (as-of 9999-12-18 with 14, horizon 9999-12-25 with 7) are the pins (inference).
- mutation: `Api.Settings.Choices` marking `current` as `days = 21` → red: `MinimumDaysTest.TestEveryValueTheApiAcceptsIsListedAsTheCurrentChoice` (after 7 and after 0). (AC 5)

**QA additions (QA, on throwaway stack `e164q`, torn down; every mutation applied as a scratchpad copy loaded into the stack, never to the tree):**
- (QA) `ci/tier2/settings.test.sh` (extended): step 4 gains nine HTTP cases at a stored 14: a new value as a string, `""`, `null` and `007` (400 `invalid-request`), `99999999999999999999`, `1e1`, `10.0` and `0.5` (400 `invalid-minimum-days` with the catalog's sentence), `14.0` against 14 (equal values, 400 `invalid-request`); the sentence is now checked for every `invalid-minimum-days` case with a whole number outside the four; no bad press adds a log entry. New step 4b walks 14 to 7 (written `7.0`), 7 to 0 (written `-0`) and 0 (written `0.0`) to 14 over HTTP: each 200 applied and validated, `GET /v1/settings` lists exactly one current choice, the new value, whose text is the line's value, the KPI line reads `Minimum days: <value>`, the status call carries the answer's state version. Passes: `settings_fails=0`, 100 checks.
- (QA) `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` (extended): `TestOnlyThePlainWholeNumbersOfTheFourAreValid` pins `Valid` true for "21", "14", "7", "0" and the numbers, false for 18 other spellings ("14.0", "-0", "007", "+7", " 7", "1E1", "0x7", and so on). The class now has 13 Test methods, all pass.
- mutation (QA): `Valid` without the four-value line, script copy run on the stack after the first restore -> red: `settings.test.sh` step 4 (`1e1` applied 200, the 10 and old-10 cases, the log-entry check, the version check, the KPI and list reads). (AC 1, edge spellings)
- mutation (QA): `Parameter Values` without 0 -> red: `settings.test.sh` step 4b (`-0` answered 400, the list, the KPI line and the version after it). (AC 3)
- mutation (QA): `Api.Settings.Choices` marking `current` as `days = 21` -> red: `settings.test.sh` step 4b (all three walk steps read `[21]|False`) and the two existing list checks. (AC 5, over HTTP)
- mutation (QA): `Valid` without its `$Match` whole-number line -> red: `MinimumDaysTest.TestOnlyThePlainWholeNumbersOfTheFourAreValid` (17 spellings) and `TestAnInvalidNewValueIsRefusedAndWritesNothing`. (AC 1, 2: only plain whole numbers)
- Measured over HTTP on the stack (stored 21): `"14"`, `""`, `null`, `007`, `true`, `-0` as an old value and equal `-0`/`-0` answer 400 `invalid-request`; `99999999999999999999`, `1e1`, `10.0`, `0.5` answer 400 `invalid-minimum-days`; `-0` as a new value is the number 0 and is applied (21 to 0); `1.4E1` is read as 14. `1E400` answers 500 `internal` (see QA issues; not pinned).

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** `MinimumDays.Valid` now takes only 21, 14, 7 and 0 (`Parameter Values`, whole number, then the date bound). The area and the command refuse every other value through it with the existing 400 `invalid-minimum-days`. The catalog sentence names the four and says what the lots call takes. The lots call is unchanged and pinned (`minimumDays=10` answers 200).

**Files changed:**
- `src/OcuDocket/Flow/MinimumDays.cls`: `Values` parameter, four-value check in `Valid`, docs.
- `src/OcuDocket/Api/Settings.cls`: doc comment only.
- `src/OcuDocket/Text/Common.cls`: the new `common.error.invalid-minimum-days` sentence.
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`: command cases 10, 30, 1; `Valid` pins; date-bound test rewritten and renamed; new walk test (7, 0, 21). 12 Test methods.
- `src/OcuDocket/Test/Api/SettingsAreaTest.cls`: refusal cases for 10, 30, 1, 9999, old 10, equal 10; message, no-command, setting and KPI assertions; literal sentence pin; choices parity with `Values`. 5 Test methods.
- `ci/tier2/settings.test.sh`: step 4 cases f to i, catalog sentence, KPI and current-choice checks.
- `ci/tier2/lots.test.sh`: the `minimumDays=10` check.

**Review:** 3 layers plus the intent audit; patches applied 4 (medium 1, low 3); deferred 0; the other findings are rejected with reasons in the triage log. Follow-up review not recommended (one medium patched).

**Verification (stack e164, fresh from a release tree, torn down):** `SettingsAreaTest` 5 of 5 and `MinimumDaysTest` 12 of 12 pass (re-run after the patches); `settings.test.sh` `settings_fails=0`; `lots.test.sh` `lots_fails=0`; `tier3/minimum-days.test.sh` `minimum_days_fails=0`; `ci/catalogs.py check`, `ci/tests/catalogs.test.sh`, `ci/static-checks.sh` green; `ci/tests/python-unit.test.sh` 976 tests pass; `ci/tests/addendum.test.sh` rc 0. Slot E: all five changed classes load and compile clean. Mutations observed are listed under Verification.

**Residual risks:** the shared sentence is public text not in the UX or PRD (veto item, Decided in-stage 1); `contract/codes.json:33` still describes the old domain (Lead notes); `settings.test.sh` step 4 has no observed-red of its own, since the script restores the stack first. Rule 20 spine rows ("Settings", "Errors on the wire") are left to the lead. `MinimumDays.cls` loaded to slot E needed `allowStorageRegeneration` because the server copy carries the compiler's Storage block.
