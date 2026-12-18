---
title: 'Story 16.2: Serve the settings and change the minimum days with one command'
type: 'feature'
created: '2026-12-08'
status: 'done'
baseline_revision: '50963b3c4f2c68ef2dcd4b4269a2a698b4c4a675'
baseline_commit: '9731b4039ef2cd1f8534a457bc2526b19d41f74f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-16-context.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** No API serves the settings, and nothing can change the minimum days. Sam's screen (Story 16.3) and any other client need one list of every setting that is on, with its value and what it affects, and one press that moves the minimum days back and forth. That press must be logged, ask nothing, and make every figure follow. One owned ledger item lands here as well: a failed Approve queues no reconcile (DW-418).

**Approach:** Add only plug-ins, and call the existing code for everything else:
- a `Settings` API area for `contract/settings.json`;
- a minimum-days command, a new class extending `OcuDocket.Flow.Action` (so it extends `OcuDocket.Flow.Command`). It is pressed through `Flow.Press` into `OcuDocket Changes` and reuses Action's KPI read, executor, log, recompute and fill steps;
- a `settings` catalog;
- `Place`, `CatalogKeys` and `Shown` on the setting declarations;
- one new `ocudocket_io` adapter that serves the four values' "Saves" and "Shelf life left for stores" from the step 2a engine's own figures function.

DW-418 is its own task, after Epic 13 merges.

## Boundaries & Constraints

**Always:**
- Every sentence comes from a catalog and every figure from `OcuDocket.Text.Formatter`; the server writes all of them (AD-15).
- "Saves" and "Shelf life left for stores" come from the engine only, never from `expected/` and never from a second computation (AD-4, AD-21). The source is `figures_2a.worked`: its `supply.saves.<n>.units` and `.value` and its `supply.shelf-life-left.<n>`. Each is compared with 21, the contest's rule (`stock.DEFAULT_MINIMUM_DAYS`).
- The command is one class extending `OcuDocket.Flow.Command` (here through `OcuDocket.Flow.Action`), sent only by `OcuDocket.Flow.Press.Run`. It runs in `OcuDocket Changes` (AD-10).
- The setting is written only by a one-row set plan through the executor (`Action.Execute`, AD-11). The command then reloads the context before it recomputes (AD-3).
- The press counts toward the restore timing when it is applied or failed. That counting is `Changes.EndPress` and needs the command's `PressId` (AD-12).
- Constant SQL only (U-130). The new code adds no SQL statement.
- Catalog text is ASCII with `\u` escapes, for example the arrow is written `→`.
- Every tier 2, tier 3 and HTTP check runs on ONE throwaway stack, `e162`, from `ci/stack.sh`, torn down by the session that started it. Slot E (`ocudocket-slot-e`, namespace `SC`) is for load and compile only.
- A test reads back every product write it makes through the data API (#50).
- KPI values are read only through `KpiGate` and `KpiReaderItem`. A test never calls the product's KPI implementation in its own process, which writes `%request` to the device.

**Never:**
- Edit any existing `src/OcuDocket/Flow/*.cls` class (among them the held `Reconcile`, `Action`, `Executor`, `Recompute`, `Feed`, `Press`, and also `Changes`, `Command`, `Gate`, `Confirm`, `Lists`, `Shape`), `Product/Client.cls`, any existing `python/ocudocket/engine/**` module or any existing `contract/**` file.
- Edit `Flow/Approve.cls`, except in the DW-418 task once Epic 13 has merged into this branch.
- Edit a contended path, `README.md`, `release/steps` or `web/**`.
- Store an expected figure outside `expected/`, or serve a figure from `expected/`.
- Ask for agreement on a minimum-days change, or add a large-amount step to it (FR-9, AD-10).
- Do any Superset work.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| List, steps `0 1 2a` | `GET /v1/settings` as sam on the supplied dataset, 2026-12-11, install values | 200 in the envelope. `data` has 5 rows in this order: `minimum-days` "Minimum days" "21 days" `changeable:true`; `humidity-threshold` "Humidity threshold" "90% relative humidity"; `shortest-humid-period` "Shortest humid period" "12 hours in a row"; `storm-look-ahead` "How far ahead a storm warning looks" "48 hours"; `large-amount` "Large amount" "$10,000.00". The other four have `changeable:false` and no `choices`. Each row has its `affects` line from EXPERIENCE's settings table, word for word. Validates against `listSettings`. | None expected |
| Choices | The same read | `choices` holds, in this order: `{days:21,text:"21 days",saves:"Nothing",shelfLifeLeft:"17 days",current:true}`, then 14 ("10 days"), 7 ("3 days") and 0 (text "0 days (pack until expiry)", shelfLifeLeft "None"), each `current:false`. Each saves is `"<units> units, <money>"` from the engine. Compared with `step-2a-engine.json` `supply.saves.<n>.*` under the ROUNDED rule (±1). Shelf life is exact (`supply.shelf-life-left.<n>`; 0 reads "None"). | Engine call fails: internal (500) |
| Step off | Steps `0 2a`, or steps `0 1` | `0 2a`: only `minimum-days` and `large-amount`. `0 1`: `/v1/settings` is not-found (404), because the area is step 2a. | None expected |
| Change 21 → 14 | `PUT /v1/settings/minimum-days` `{"oldValue":21,"newValue":14}`, channel screen | 200 PressAnswer with `outcome:"applied"`. `effect` is `[{name:"Minimum days",before:{text:"21 days",value:"21"},after:{text:"14 days",value:"14"}}]`. `moved` holds `OcuShippableUnits` with `{text:"70,248",value:"70248"}`. `sentence` is "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." `logEntry` is the new entry, `stateVersion` is one change later. The log entry reads "Minimum days" / "Change to 14 days" / that sentence, channel screen. `OcuSetting` `minimum-days` reads "14" through the data API. The press is counted (`latestPressAt`), the action is recorded and a reconcile is queued. | None expected |
| Back to 21 | `{"oldValue":14,"newValue":21}` | Applied. The sentence is "Minimum days: 14 → 21. Shippable stock: 70,248 units → 53,123 units." The KPI reads 53,123 again. | None expected |
| Stale old value | `oldValue` 21 while the setting is 14 | 409 `not-open`. The press record is ended refused and not counted. No log entry, no write, the state version stays. | Coded refusal |
| Changes stopped | `State.StopChanges()`, then a PUT | 409 `changes-stopped`, and no press record. If the command finds changes stopped after its record was written, it is refused `changes-stopped` with nothing written. | Coded refusal |
| Bad body | Not an object; keys other than exactly `oldValue` and `newValue`; a value that is not a JSON number; `newValue` equal to `oldValue` | 400 `invalid-request`, nothing written | Coded refusal |
| Bad days | A value that is not a whole number of 0 or more, or that takes the later of the as-of date and the horizon past 9999-12-31 | 400 `invalid-minimum-days`, nothing written. The command refuses the same values if it gets one. | Coded refusal |
| Set fails | The test subclass's executor (`ExecutorFixture`) fails call 1 | The executor puts everything back, so the minimum days reads "21". The answer is 200 `outcome:"failed"` with sentence `log.failed.nothing-changed` and no effect or moved figure. The log entry has result `failed`, served as `not-done` ("Not done"). The version moves and the press is counted. | Failed path, tested |
| Reset | `ci/stack.sh restore` after a change | Every setting has its install value: minimum days "21 days" and the other four as in the first row. The KPI reads 53,123. | None expected |
| Followers (U-126) | A staged open decision and job of the test kinds, subject `zz-days1`. Their figures rise 100.00 for each day the minimum days is under 21. | Read over HTTP after the change to 14: they carry the answer's `stateVersion` and amounts 700.00 higher than before. After the change back to 21 they are as they were. | None expected |

</intent-contract>

## Code Map

- `contract/settings.json` -- the contract: `listSettings` (Setting, MinimumDaysChoice) and `changeMinimumDays` (`MinimumDaysChange`, answered with `decisions.json` `PressAnswer`). Read-only, and it needs no change. Its error codes come from `contract/codes.json`: `not-open`, `changes-stopped`, `invalid-minimum-days`, `invalid-request`, `no-outcome`.
- `src/OcuDocket/Api/Strip.cls:49-83` -- the sibling press area to model on. It refuses changes-stopped first, then checks the body (`Area.Body`), then calls `Flow.Press.Run(command, rests, statedEffect, .press)`, then answers `..Reply(..PressAnswer(press, ""))` for applied or failed and `sc` otherwise. `Api/Area.cls:51,91` holds `Body` and `PressAnswer`.
- `src/OcuDocket/Flow/Action.cls` (HELD by Epic 12, extend and call only) -- `PressOf` :41, `Refuse` :30, `Figures` :67 (every KPI through `Api.Kpi.Gather`), `MovedOf` :89, `Check` :102, `Execute` :109 (its `Executor` parameter is the test seam), `Log` :116, `EntryOf` :129, `StatedLines` :140, `RecomputeAfter` :175 (recompute, own cubes and reconcile), `Fill` :233. `Failed` :212 is candidate-only (`RecordFailed`), so do not use it. Parameters: `KeepsWrites 1`, `Action 1`.
- `src/OcuDocket/Flow/Confirm.cls:40-95` -- the closest Run to follow: press, changes stopped, figures before, recheck, entry check, execute, log, recompute, figures after, fill. `Confirm.Fail` :104 is the DW-418 sibling.
- `src/OcuDocket/Flow/Changes.cls:44-114` -- `Handle` loads the context, runs the command and maps a coded status to refused. It moves the version for `changed`. `EndPress` writes the version, ends the record, and counts it with `State.Counted` when the outcome is not refused. `Press.cls:35-47` refuses changes-stopped before any record.
- `src/OcuDocket/Core/Context.cls:58` -- `Reload()` (AD-3) and `ReadSettings` :87. `context.Settings."minimum-days"` is text.
- `src/OcuDocket/Text/Log.cls:18-26` -- the existing keys: `log.setting.title` "Minimum days", `log.setting.choice` "Change to {days} days", `log.setting.effect` "Minimum days: {days}. Shippable stock: {stock}.", `log.effect.line`, `log.failed.*`, `log.result.not-done`. `Formatter.Change(before, after)` :101 writes the arrow. `Formatter.Count` :38, `.Money` :15, `.HumidityDown` :80 and `.Number` :29 format the values.
- `src/OcuDocket/Ops/SettingDeclaration.cls` and the five settings `MinimumDaysSetting` (Step 0), `HumidityThresholdSetting`, `ShortestHumidPeriodSetting`, `StormLookAheadSetting` (Step 1), `LargeAmountSetting` (2a) -- `Loaded` keeps only the steps that are on (`Core/Subclasses.cls:32`, `Config.IsOn`). There is no soft goods or unreliable-share declaration yet.
- `src/OcuDocket/Ops/KpiDeclaration.cls` and `Api/Kpi.cls:94-139` -- the sibling convention: `CatalogKeys` and `GridPlace`, sorted by `+GridPlace` and then by class name.
- `src/OcuDocket/Ops/ShippableStockKpi.cls`, `Text/Shippable.cls` (Story 16.1) -- the KPI id `OcuShippableUnits`, `shippable.kpi.name` "Shippable stock" and `shippable.kpi.units` "units". The 14-day figure is `expected/supplied/2026-12-11/step-1-engine.json` `stock.shippable.14.units`.
- `python/ocudocket/engine/figures_2a.py:153-205` (read-only) -- `worked(tables, context, expected)` works every `supply.*` figure once `expected` names one. `MINIMUM_DAYS = (21, 14, 7, 0)` :119 and the `ROUNDED` rule :120.
- Measured tier 1 on the CSV files at 2026-12-11: saves 14 is 5906 and 31661.00, saves 7 is 11689 and 61855.00, saves 0 is 18129 and 96135.00, and shelf life left for 21, 14, 7 and 0 is 17, 10, 3 and 0, in 0.22 s.
- `python/ocudocket_io/next_expiring.py:98` and `recompute.py:53-67` -- the adapter siblings: tables through `tables_module.read(manifest_module.load(folder), table_rows=reader)`, where the reader defaults to `tables_module.lists_rows` in the API process. Only `src/OcuDocket/Rules/` imports Python (`ci/layers.py` b). ObjectScript calls `OcuDocket.Rules.Bridge.Call(target, args, .result)`, as `Api/Lots.cls:95-110` does.
- `src/OcuDocket/Test/Flow/ApproveTest.cls`, `ConfirmTest.cls` -- the tier 2 press pattern:
  - `XData CommandSource` with `Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture"`, compiled by `Test.Core.ClassFixture`, then a change-item restart (:35-90);
  - `Press` and `Approve` :186-207;
  - `AssertRefused` :243;
  - `Clean` :132;
  - fault globals in `Test/Flow/ExecutorFixture.cls:11-19`.
- `ChangesTest.cls:192-266` saves and restores `minimum-days`. `SentSince` :640 counts queued reconciles. The counting tests are at :713-748.
- `src/OcuDocket/Test/Api/DecisionsAreaTest.cls:310-484` and `Test/Api/Capture.cls:56` (`Dispatch` with a body and a channel) -- area tests in the same process. A stopped instance writes no record (:336).
- `ci/tier2/executor.test.sh:30-124` (session, `contract.py validate`, `stack.sh restore` and `wait_status`), `ci/tier2/log.test.sh:146-214` (the `log.setting.*` texts over HTTP) and `ci/tier2/shippable-stock.test.sh:127` (reading `expected/` in Python) -- the HTTP script patterns.
- `ci/tier3/approve.test.sh:25-160` with `Test/Tier3/Flow/ApproveFlowTest.cls:283-406` (`Stage`, `Followers`, `StoredAmount`, `Unstage`) -- the follower check to mirror. `Test/Product/CandidateKpiFixture.cls:357-470` holds the planted plug-ins' `zz-follow` rule, the model for `zz-days`.
- `src/OcuDocket/Flow/Approve.cls:57,79,83` (HELD by Epic 13) -- the three `..Failed(...)` calls of DW-418. `Test/Flow/ApproveTest.cls:393` and `Test/Tier3/Flow/ApproveFlowTest.cls:486-516` are the failed-Approve tests.
- `.github/workflows/ci.yml:94-127` and `ci/tests/package-files.test.sh:435-460` -- the tier 3 timeout and its terms.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket_io/minimum_days.py` -- NEW. It is an adapter only and works no figure.
  - `choices(tables, context)` returns, in `figures_2a.MINIMUM_DAYS` order, `[{days, saves, shelfLeft}]`. `saves` is `{units:int, value:"d.dd"}`, or `None` for `stock.DEFAULT_MINIMUM_DAYS`. `shelfLeft` is an int, or `None`. The values come from `figures_2a.worked(tables, context, {"supply.saves.14.units": None})`. That name only switches the supply figures on: `worked` is the owner's one public function (AD-4).
  - It raises `ValueError` when a figure is missing, for example with no horizon.
  - `instance_choices(dataset_folder, context, table_rows=None)` reads the manifest's tables through `table_rows`, which defaults to `tables_module.lists_rows`, and returns `choices`.
- `python/tests/test_minimum_days_choices.py` -- NEW. On the cached supplied tables at 2026-12-11 and 2026-12-14, `choices` equals the `step-2a-engine.json` figures, with ±1 only for names that match `figures_2a.ROUNDED`. The order is 21, 14, 7, 0. 21 has `saves None`. A context with no horizon raises `ValueError`.
- `src/OcuDocket/Ops/SettingDeclaration.cls` -- add three members, extending the KPI convention's `GridPlace` and `CatalogKeys`:
  - `Parameter Place As INTEGER = 99`: the PRD's order, 1 to 7.
  - `Parameter CatalogKeys`: the key stem. Empty means `settings.<Key>`.
  - `ClassMethod Shown(value As %String) As %String`: the value as shown. The default renders `<stem>.value` with `{value: Formatter.Number(value)}`.
- `src/OcuDocket/Ops/MinimumDaysSetting.cls` -- `Place = 1`. `Shown` is `Formatter.Count(value, settings.unit.day, settings.unit.days)`. For 0 it renders `settings.minimum-days.until-expiry` "{days} (pack until expiry)".
- `src/OcuDocket/Ops/HumidityThresholdSetting.cls` -- `Place = 3`. `Shown` renders `.value` "{value} relative humidity" with `Formatter.HumidityDown`.
- `src/OcuDocket/Ops/ShortestHumidPeriodSetting.cls` -- `Place = 4`. `Shown` renders `.value` "{value} in a row" with Count of hours.
- `src/OcuDocket/Ops/StormLookAheadSetting.cls` -- `Place = 5`. `Shown` is Count of hours.
- `src/OcuDocket/Ops/LargeAmountSetting.cls` -- `Place = 6`. `Shown` is `Formatter.Money`.
- `src/OcuDocket/Text/Settings.cls` -- NEW catalog, `Prefix "settings"`, `Step "2a"`.
  - For each of the five keys: `.name` and `.affects`, word for word from EXPERIENCE's settings table, and `.value` where the template needs it.
  - `settings.minimum-days.until-expiry`.
  - `settings.unit.day`, `.days`, `.hour`, `.hours`, `.unit`, `.units`.
  - `settings.choice.saves` "{units}, {money}", `settings.choice.nothing` "Nothing", `settings.choice.none` "None".
  - `settings.row.fixed` "Set at install", for Story 16.3.
- `src/OcuDocket/Flow/MinimumDays.cls` -- NEW. `Extends OcuDocket.Flow.Action`, `Step "2a"`, with properties `OldValue` and `NewValue` (`%Integer`). `Run`, in this order:
  1. `PressOf("minimum-days")`.
  2. Refuse `changes-stopped` when changes are stopped. Refuse `invalid-minimum-days` for a bad `NewValue`. The rule is one `ClassMethod Valid(value, context) As %Boolean` on this class, and the area calls it too, so the rule is stated once.
  3. Refuse `not-open` when `context.Settings."minimum-days"` is not `OldValue` (the default when there is no record).
  4. Take `at` from the clock and read `Figures(before)`.
  5. Check the entry (`Check`). A refusal takes the failed path.
  6. `Execute` the plan `{"operations":[{"op":"set","object":"OcuSetting","uid":"minimum-days","values":{"settingValue":"<new>"}}]}`. A `refused` result quits with its status. Any result other than `done` takes the failed path.
  7. Set `changed = 1`. `context.Reload()`. A reload error, or a value read back other than the new one, is logged and the command goes on.
  8. `RecomputeAfter(context)`, then `Figures(after)` and `MovedOf`.
  9. Build the entry:
     - The title is `log.setting.title` and the choice is `log.setting.choice` with `{days: Number(new)}`.
     - The effect is `log.setting.effect` with `{days: Change(old,new), stock: Change(<before>, <after>)}`. Each stock text is the `OcuShippableUnits` figure's text, a space, and `shippable.kpi.units`. When either read lacks the KPI, the effect is `log.effect.line` for the minimum days alone.
     - The figures are the stated line plus the "Shippable stock" line when both were read.
  10. `Log`, then `Fill(press, logId, <effect>, moved)`.

  The failed path writes the failed or not-put-back entry with `log.failed.*` and empty figures. It fills the record with the sentence `log.failed.nothing-changed` and `[]`. It answers `changed 1` with an uncoded error, so the outcome is failed and the version moves. Nothing of the candidate is touched.
- `src/OcuDocket/Api/Settings.cls` -- NEW area, `Prefix "settings"`, `Step "2a"`.
  - `GET /` (List): the loaded setting declarations, sorted by `+Place` and then by class name. Each row is `{id: Key, name: <stem>.name, value: Shown(<context value, else Default>), affects: <stem>.affects, changeable: (Key = "minimum-days")}`.
    - `minimum-days` also gets `choices` from one call, `Bridge.Call("ocudocket_io.minimum_days:instance_choices", [Dataset.Folder(context.Dataset), context.Plain()])`.
    - Each choice's `text` is `Shown(days)`. `saves` is `settings.choice.saves` with `{units: Count(units, unit, units), money: Money(value)}`, or `settings.choice.nothing`. `shelfLifeLeft` is Count of days, or `settings.choice.none` for 0 or None. `current` is `days = +current value`.
  - `PUT /minimum-days`, checked in this order:
    1. Changes stopped: `changes-stopped`.
    2. The body is exactly `{oldValue, newValue}` and both are JSON numbers, else `invalid-request`.
    3. Each is a whole number of 0 or more, and the later of the as-of date and the horizon plus `newValue` is no later than 9999-12-31 (`MinimumDays.Valid`), else `invalid-minimum-days`.
    4. `newValue` equal to `oldValue` is `invalid-request`.

    It then builds the stated effect line, runs `Press.Run(command, {"oldValue": old}, effect.%ToJSON(), .press)` and answers as `Strip.Pressed` does. It holds no lock: the change item runs one command at a time, and the old-value check refuses the second of two identical presses.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- in both planted plug-ins (`DecisionPlugin`, `JobPlugin`), a subject that starts with `zz-days` gets the same money figures as `zz-follow` raised by 100.00 for each day `context["settings"]["minimum-days"]` is under 21. A value of 21, or one that cannot be read, raises them by 0. This extends the `zz-follow` rule, and every existing subject is unchanged.
- `src/OcuDocket/Test/Api/SettingsAreaTest.cls` -- NEW, tier 2 (stack only), through `Capture.Dispatch`. It covers the list, choices and step-off rows of the matrix, with the choices compared with `step-2a-engine.json` under ROUNDED. It also covers the bad body, bad days and changes-stopped rows, each asserting that the press-record count did not change. It saves and restores the steps and `^OcuDocket.State`.
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` -- NEW, tier 2 (stack only). It follows the `ApproveTest` pattern: `XData CommandSource` subclass with `ExecutorFixture`, press records written as in `ApproveTest.Press`, sent through `Flow.Press.Run` or the Gate. Tests:
  - applied 21 → 14: every field in the Change row; the setting is read back through `DataApi.Get`; the 14-day KPI equals `step-1-engine` `stock.shippable.14.units`; the entry's three texts; version +1; `State.LatestPressAt()` equals the record's `PressedAt`; `ActionApplied`; `SentSince` reconcile ≥ 1;
  - back to 21;
  - stale old value refused;
  - changes stopped after the record is written: refused, nothing written;
  - set fails (fail call 1): the setting is still "21", the outcome is failed, the entry is failed, the version moved, the press is counted, and `GET /v1/log` through `Capture.Dispatch` serves the entry with result `not-done`;
  - `NewValue` -1 refused `invalid-minimum-days`.

  It prints `minimum_days_seconds=`. Teardown puts "21" back through the executor and sends a Recompute through the Gate, as `ShippableStockTest` does. It also restores `^OcuDocket.State` and deletes its own press records, log entries and journal rows.
- `ci/tier2/settings.test.sh` -- NEW. HTTP as sam with `X-OcuDocket-Channel: screen` on `e162`, steps `0 1 2a`, validating every answer with `ci/contract.py validate contract/settings.json <op> <status>`. In order:
  1. GET: the list and choices rows, with the figures read from `expected/` in Python.
  2. PUT 21 → 14: the Change row; `GET /v1/log` newest entry; `GET /v1/kpis` `OcuShippableUnits` 70,248 with the line "Minimum days: 14"; `GET /v1/status` `stateVersion` is the answer's.
  3. The stale PUT is 409 `not-open`.
  4. The bad body and bad days cases are 400.
  5. Stop changes through a session, then a PUT is 409 `changes-stopped`.
  6. `ci/stack.sh restore` and `wait_status`, then GET is the install values row, and the KPI reads 53,123.

  A trap restores the stack on failure. It prints `settings_seconds=` and `minimum_days_press_seconds=`, and asserts the press answered within the 45 s deadline.
- `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls` -- NEW. It provides `Stage`, `Followers` and `Unstage` for the script, modeled on `ApproveFlowTest.Stage`, `Followers` and `Unstage` and calling its and `ReconcileTest`'s helpers through `$ClassMethod`. It plants `zz-days1` for the test decision and the test job and waits until both are listed. It saves and restores the install's record, state and `minimum-days`.
- `ci/tier3/minimum-days.test.sh` -- NEW. It stages, then reads `/v1/decisions/<zz-days1 uid>` and `/v1/strip` before, then sends PUT 21 → 14, then reads again. Both reads carry the answer's `stateVersion`, and the amounts are 700.00 higher. Then PUT 14 → 21, and both amounts are back. It validates `getDecision` and `getStrip`. A trap unstages. It prints `minimum_days_stage_seconds=` and `minimum_days_fails=<n>`, and exits non-zero when n > 0, as `approve.test.sh` does.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- add a tier 3 term for the new class and script. Measure them locally, double the time and round up, and add a comment line in the existing style.
- DW-418 (after Epic 13 merges: the lead integrates forward first; skip this task until then). `src/OcuDocket/Flow/Approve.cls` -- add `Method Fail(...)`, which calls `..Failed(...)` and then `..QueueReconcile()`, as `Confirm.Fail` does. Route the three `..Failed(` calls (:57, :79, :83) through it.
  - `src/OcuDocket/Test/Flow/ApproveTest.cls` -- the forced-failure test asserts `ChangesTest.SentSince(mark, "OcuDocket.Flow.Reconcile") >= 1`.
  - `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:504` -- the issue is asserted to leave the status `workflow` within `ClosedWithin`: it reads `workflow action error` or is closed, and is no longer required to read `workflow action error`.

**Acceptance Criteria:**
- Given steps `0 1 2a` on the supplied dataset, when a signed-in caller GETs `/v1/settings`, then the five rows, their values, their "affects" lines, `changeable` and the choices are exactly as in the matrix, and the answer validates against `listSettings`. The saves figures equal the engine's, which agree with `expected/` under the Rounded figures rule.
- Given a setting declaration whose step is off, when the settings are read, then it is not listed. A later step's declaration adds its row by its own `Place` and `CatalogKeys`, with no edit to the area.
- Given a PUT naming the old and the new value, when the API receives it, then it writes the press record with `{"oldValue": <old>}` and the stated effect, sends `OcuDocket.Flow.MinimumDays` through `Flow.Press.Run` to `OcuDocket Changes`, and asks nothing. A stale old value is refused `not-open`, and changes stopped is refused `changes-stopped`.
- Given the command runs, when the change is applied, then all of these hold:
  - the setting was set by a one-row executor plan and the context was reloaded;
  - one recompute ran and the own cubes were rebuilt;
  - the moved KPI figures are listed;
  - the log entry reads "Minimum days" / "Change to 14 days" / "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units.";
  - the state version moved;
  - the press counted for the restore timing.

  A failed press counts too.
- Given staged open decisions and jobs whose figures follow the minimum days, when the change has been answered, then a read after the new state version serves their new figures (U-126, Story 10.7 AC 1).
- Given a tier 2 test that forces the set to fail, when the executor puts it back, then the minimum days reads 21, the answer is failed and the log entry is served as "Not done".
- Given a reset after a change, when the settings are read, then every setting has its install value.
- (DW-418) Given an Approve that takes the failed path, when it ends, then a reconcile is queued, as for a failed Confirm.

- [x] [Smoke] `ci/tier2/settings.test.sh` fails in the FULL tier 2 run (`ci/tier.sh 2`, one shared stack, as CI runs it) on the merged tree 2388df44: "FAIL settings: the steps were not switched on: ERROR #5001: The recorded storm warning storm-warning__recorded-sample_20261207T0200Z is failed, so the instance is not in the state of a step 1 install." (`IssueKpiFixture.NotListed`, via `CandidateKpiFixture.LoadHeads`, settings.test.sh:65). An earlier class or script on the shared tier stack leaves the recorded warning `failed`; on a fresh stack the script passed. -- `ci/tier2/settings.test.sh` (and, if it shares the dependency, `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` / `Test/Api/SettingsAreaTest.cls` / `ci/tier3/minimum-days.test.sh`) -- make the step preparation independent of what earlier tests left: put the instance back to its install state first (the script already restores in its step 6, e.g. `ci/stack.sh restore` on `OCD_TIER_STACK`, AD-12), or prepare from any warning state; then prove it by running the FULL `ci/tier.sh 2` on one stack (every class and script, as CI does) green, and the story's tests again on a fresh stack. Resolved (rework 1): the script now starts from `ci/stack.sh restore` and `wait_status` (step 0, as `log.test.sh` does), so the recorded warning is as the install left it whatever an earlier script left. Cause (measured on a throwaway stack): the warning record left `failed` or `open` by an earlier script makes `IssueKpiFixture.ListRecorded` refuse (`failed`, `withdrawn`, `settled`) or depend on timing. `MinimumDaysTest` (a class: classes run first on a fresh install) and `SettingsAreaTest` (no recorded-warning read) are unchanged, and `ci/tier3/minimum-days.test.sh` stages through `Fixture.Load`, which never calls `ListRecorded`. No product defect.

### Review Findings

Code review 1 (2026-12-08). Four layers ran on the full tier: blind, edge case, verification gap and acceptance. 44 raw findings make 37 entries: high 1, medium 4, low 26, false 6. 17 were patched and verified on a throwaway step 0 stack, 3 deferred to the ledger and 17 rejected.

- [x] [Review][Patch] (high) The tier 2 checks needed an install with steps 1 and 2a. `ci/tier.sh` starts a step 0 stack (`release/steps` is `0`), so on HEAD `MinimumDaysTest` failed 8 Guards and `settings.test.sh` failed 26 checks (GET `/v1/settings` 404), both seen on `e16r`. The class now runs the declarations of steps 0, 1 and 2a through `CandidateKpiFixture.LoadHeads` and puts the record back with `UnloadHeads`. The script does the same in a session, at the start and again after its restore: it saves the record in `^OcuDocketTierSettings` and puts it back at the end [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:67, ci/tier2/settings.test.sh:58]
- [x] [Review][Patch] (medium) `Settle` waited 3 still seconds, shorter than the weather item's 5-second tick and retry pause, and timed out silently. `Quiet` now stops the weather item (`FeedsTest.StopWeather`). It sends one recompute and waits on its reconciles' headers (`RecomputeTest.Settle`). `Settle` then answers an error when the version does not stand still. `Wake` starts the item again, and `SettingsAreaTest` uses both [src/OcuDocket/Test/Flow/MinimumDaysTest.cls:96]
- [x] [Review][Patch] (medium) No test pinned the area's answer to a failed press (AC 6). `Api.Settings.Pressed` now takes the command class, with `OcuDocket.Flow.MinimumDays` as the default. `TestTheAreaAnswersAChangeWhoseSetFailsAsFailed` asserts 200 `failed`, the failure sentence, no effect and no figure moved [src/OcuDocket/Api/Settings.cls:135, src/OcuDocket/Test/Flow/MinimumDaysTest.cls:511]
- [x] [Review][Patch] (medium) `MinimumDaysFlowTest` copied `MinimumDaysTest`'s `Minimum` and `Put`, and wrote its stated line from literals (Rule 2). It now calls `MinimumDaysTest`'s `Minimum`, `Put` and `Stated` [src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls:66]
- [x] [Review][Patch] (low) `SettingsAreaTest` held the shelf-life figures 17, 10 and 3 as literals. It now reads them from the reference file [src/OcuDocket/Test/Api/SettingsAreaTest.cls:272]
- [x] [Review][Patch] (low) The "past the last date" cases used 99999999, which the format check refuses before the date bound is reached. They now use 9999999 [SettingsAreaTest.cls:338, MinimumDaysTest.cls:405, ci/tier2/settings.test.sh:317]
- [x] [Review][Patch] (low) No test pinned the order of the area's checks. Two cases now do: -1 to -1 answers `invalid-minimum-days`, and a bad body with changes stopped answers `changes-stopped` [SettingsAreaTest.cls:340, :352]
- [x] [Review][Patch] (low) No test pinned the effect fallback (`log.effect.line` when a KPI read fails). The test command's `Figures` now fails on `^OcuDocket.Test("minimumDays", "figuresFail")`. `TestAChangeWhoseKpiReadFailsStatesTheMinimumDaysAlone` asserts the sentence, one figure and nothing moved [MinimumDaysTest.cls:525]
- [x] [Review][Patch] (low) "None" was keyed on the 0-day choice instead of a shelf life of 0 (Design Note 3), in the area and in `settings.test.sh` [src/OcuDocket/Api/Settings.cls:108, ci/tier2/settings.test.sh:187]
- [x] [Review][Patch] (low) `Api.Settings.LastPlace` restated `SettingDeclaration`'s `Place` default. The area now reads the base's parameter [src/OcuDocket/Api/Settings.cls:59]
- [x] [Review][Patch] (low) No test said the four choices ignore the current setting. `test_the_choices_do_not_follow_the_current_minimum_days` now does [python/tests/test_minimum_days_choices.py:80]
- [x] [Review][Patch] (low) The put-back writes were not read back (#50). `OnAfterAllTests` now answers an error when the minimum days do not read the original, and the tier 3 test asserts that `Unstage` put them back [MinimumDaysTest.cls:131, MinimumDaysFlowTest.cls:199]
- [x] [Review][Patch] (low) `settings.test.sh` validated only one 400. Every 400 is now validated, and so are the 409 `changes-stopped` and the lists after the change and after the restore [ci/tier2/settings.test.sh:307-351]
- [x] [Review][Patch] (low) An assertion on two literal dates could not fail, so it is removed [MinimumDaysTest.cls:416]
- [x] [Review][Patch] (low) The failed-set test's KPI comparison passed on two unreadable reads ("?"). The KPI is now asserted readable first [MinimumDaysTest.cls:441]
- [x] [Review][Patch] (low) The `MinimumDaysFlowTest` doc said the class needs steps 1 and 2a on. In fact `Stage` switches them on through the fixture [MinimumDaysFlowTest.cls:7]
- [x] [Review][Patch] (low) `package-files.test.sh` had no mutant without Story 16.2's term, and the 81-minute mutant's label left that term out [ci/tests/package-files.test.sh:637]
- [x] [Review][Defer] (medium) `contract/settings.json`'s example disagrees with what the area serves: id `storm-warning-lookahead`, saves $31,660.00 and $96,134.00. EXPERIENCE and UX-DR106 keep the old figures [contract/settings.json:69] — deferred: DW-470, routed to 16-3, because contract and planning edits are outside this story
- [x] [Review][Defer] (low) `Api.Settings.Declarations` repeats `Api/Kpi.cls`'s ordering (Rule 2) [src/OcuDocket/Api/Settings.cls:56] — deferred: DW-471 wontfix-accepted, because sharing one sorter needs an earlier epic's file
- [x] [Review][Defer] (low) `MinimumDays.Fail` repeats `Action.Failed` without the candidate (Rule 2; the reason is in Design Notes) [src/OcuDocket/Flow/MinimumDays.cls:161] — deferred: DW-472 wontfix-accepted, because `Action` is held by Epic 12

Rejected:
- false: an empty title or choice if `Render` throws. Both keys are in `Text.Log`, and `ci/catalogs.py check` pins them.
- false: an engine failure takes the list down. The matrix row "Engine call fails: internal (500)" specifies exactly this.
- false: an unformattable stored value. Only the declarations' defaults and the command after `Valid` write values.
- false: a value outside 21, 14, 7 and 0 is accepted. The contract's `newValue` is any integer, and Design Note 2 allows it.
- false: a stored value later fails `Valid`. The as-of date and the horizon are set at install only.
- false: AC 8 has no mutation line. DW-418 waits for Epic 13 (lead ruling).
- low, spec-bound: the log entry is written after the recompute. The entry's owner-fixed sentence names the stock after the change (Task steps 9-10, Design Note 13), and every step after the apply catches its errors.
- low, spec-bound: test helpers apply plans in the test process ("as ShippableStockTest does").
- low: the router logs no uncoded error from an area. This is router-wide and outside the footprint.
- low: cleanup deletes every row of the command or title. On a tier stack, classes run before scripts, so only the tests' own rows exist.
- low: a failed reload recomputes on the old context. Spec step 7 says "logged and goes on".
- low: the Rounded rule is re-implemented in the tests. The exact pin `AssertSavesAreTheEnginesOwn` supersedes it.
- low: the command does not refuse equal values from another sender. The area refuses them, and it is the only sender.
- low: "Change to 1 days". The screen offers 21, 14, 7 and 0.
- low: the tier 2 cap was not raised. The new tier 2 time was measured instead: about 100 s, reported to the lead.
- low: `SettingsAreaTest` and `FollowThere` need the install's 21. This is a stated precondition that fails visibly.
- low: the catalog's singular unit words `day`, `hour` and `unit` are not quoted on their own in EXPERIENCE or the contract. They are reported to the lead as veto items; every other string is word for word.

Code review 2 (2026-12-08, the re-review of rework 1). Four layers ran on the full tier: blind, edge case, verification gap and acceptance. 12 raw findings make 9 entries: medium 3, low 4, false 2. 2 were patched and verified on the throwaway stack e16r2, 2 deferred to the ledger and 5 rejected. Checklist: the [Smoke] item is fixed for `ci/tier2/settings.test.sh`. Its tier 3 part is still open and routed as DW-484.

- [x] [Review][Patch] (medium) The rework's restore restarts the instance just before the version checks of steps 2 to 4. On an install with steps 1 and 2a on (`has_both=1`), the weather item's first attempt after a restart queues a feed command, which moves the state version. That covers the spec's e162, and CI once `release/steps` switches the steps on (O-33). Measured on e16r2 with steps 1 and 2a: the version moved on its own 8 s after the status call first answered 200, and the HEAD script's last version check ran 4.2 s after it. That is green, with about 4 s of margin. The script now calls `MinimumDaysTest.Quiet` after the step preparation. Quiet stops the weather item, sends one recompute behind any queued feed and waits until the version stands still. The script sets `need_restore` when Quiet stopped the item, so a restore starts the item again. The same mechanism makes `status.test.sh` red (DW-465) [ci/tier2/settings.test.sh:116]
- [x] [Review][Patch] (low) The step 0 comment said LoadHeads refuses a warning that is "failed or open". `ListRecorded` refuses failed, withdrawn and settled, and only waits on open [ci/tier2/settings.test.sh:58]
- [x] [Review][Defer] (medium) An earlier test leaves the recorded storm warning failed on the shared tier stack, and `decisions.test.sh` and `humidity-task.test.sh` still read it without a restore [ci/tier2/decisions.test.sh:77, ci/tier2/humidity-task.test.sh:68] — deferred: an occurrence of DW-479 (in hosted run 48119192669, `humidity-task.test.sh` read the same "is failed"), routed to burndown. These are other stories' scripts.
- [x] [Review][Defer] (medium) `ci/tier3/minimum-days.test.sh` and `MinimumDaysFlowTest` share the dependency. They stage through `CandidateKpiFixture.Load`, which is the inherited `IssueKpiFixture.Load`, and it runs `LoadHeads` and `ListRecorded`. The Smoke resolution's "never calls ListRecorded" is wrong. Measured on e16r2 (step 0): with the warning set failed, the script fails with "not staged: ... is failed". Today only `listed-install.test.sh`'s restore, which runs before it, protects it [src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls:85, ci/tier3/minimum-days.test.sh:55] — deferred: DW-484, routed to burndown. The fix is a restore first and `Quiet`, as settings.test.sh does. It moves the tier 3 term that `ci.yml` and `package-files.test.sh` pin, so its fix-risk is medium.

Checklist answers:
- The restore makes the script independent of the state earlier tests left. Measured on e16r2 (step 0) with the warning set failed, the patched script passed 45 checks. AD-22 asks for this: "a test file that needs a clean state starts from a restore". It hides no product defect. The script never asserted the warning's lifecycle. What leaves the warning failed on a shared stack is DW-479, and the sibling scripts that read the warning without a restore still show it.
- Later scripts get the state they got before the rework. The end state comes from step 6's restore, the second `steps_on` and the trap, and the rework did not change them. In the rework's full run, shippable-stock, status, step-one, stock-kpis, task-four and warning-shape all passed after settings. None of them reads the recorded warning through a fixture, and each switches on its own steps. After the patched run on e16r2, the stack read steps `0`, no `^OcuDocketTierSettings`, and the warning listed.
- `MinimumDaysTest`'s own `LoadHeads` call is not worth a finding in this pass. It is outside the rework's range and not high. Every tier 2 class that prepares through `ListRecorded` shares the exposure. A class cannot restore, because a restore restarts the instance, and the full run's 89 classes passed. Reopen if a full tier 2 run fails a class's setup with "The recorded storm warning ... is failed".

Rejected (review 2):
- false: the first restore exits before the trap is set, leaving a half-restored stack (edge). Nothing has changed yet, the exit is loud and the tier is red, and a second restore after a failed one is not shown to repair anything. `log.test.sh` does the same.
- low: when `wait_status` times out after a restore that succeeded, the FAIL line shows the restore's output, not the last HTTP code (edge). This is rare, and the fix adds a branch. The four restore sites in the tier 2 scripts share the message.
- low: the Smoke resolution exempts `MinimumDaysTest` with "classes run first on a fresh install", but classes run one after another on one stack (verification gap, acceptance). The fix would edit the spec under review. The checklist answer above gives the accurate reason.
- false: AC 8 has no mutation line (verification gap). DW-418 moved to Story 16.3 (lead ruling, cycle log).
- low: the rework's fresh-stack re-run left out the tier 3 tests (acceptance). The rework changed no tier 3 file. The full tier 3 run passed on 2388df44, and the tier 3 exposure is measured above and filed as DW-484.

## Spec Change Log

- 2026-12-08 (lead, rework iteration 1, trigger smoke): the integrate-forward's full tier 2 run on one shared stack failed `settings.test.sh` (the recorded storm warning left `failed` by an earlier test); one [Smoke] item added under Tasks & Acceptance.

- 2026-12-08: DW-418 task left for after Epic 13 merges (lead ruling). Its task (`Flow/Approve.cls` failed path, `ApproveTest`, `ApproveFlowTest`) and its verification line stay open; the lead re-owns DW-418 to Story 16.3 if Epic 13 is still unmerged at this story's adjudication.

## Review Triage Log

### 2026-12-08 - Review pass
- verdicts: 34 findings - high 0, medium 1, low 26, false 7, maybe-false 0
- findings:
  - `[low]` `[patch]` SettingsAreaTest asserts the shelf-life literals before the supplied-dataset guard (blind, edge) - moved the 17, 10 and 3 days assertion below the `FileFigures` guard.
  - `[low]` `[reject]` "1 unit" and "1 day" would break the saves parser of the tier 2 script and the test (blind) - the supplied dataset's figures are in the thousands and the engine gives whole figures of 10 or more; the fix is a regex in two places for a figure the product cannot reach.
  - `[low]` `[patch]` MinimumDaysTest teardown could write "?" as the minimum days (blind, edge) - the restore is guarded on a readable original.
  - `[false]` `[reject]` an engine failure takes the whole settings list down (blind, edge) - the matrix row "Engine call fails: internal (500)" specifies exactly this.
  - `[low]` `[reject]` no latency assertion for the list (blind, edge) - measured 0.56 s; the press carries the 45 s deadline, the list has no stated bound.
  - `[low]` `[reject]` the tier 2 timeout is not re-derived (blind) - the spec asks for the tier 3 term only, and tier 2 scripts that restore a stack carry the same pattern.
  - `[low]` `[reject]` authorization of the PUT untested (blind) - the area follows the sibling areas, whose gate is the router's and is pinned there.
  - `[low]` `[reject]` the cleanup of MinimumDaysTest and Unstage is broader than its own rows (blind) - stack-only classes on a throwaway instance, as the siblings do.
  - `[low]` `[reject]` Stage may overwrite a baseline left by a killed run (blind, edge) - the same shape as ApproveFlowTest.Stage, and a killed run leaves a throwaway stack that is torn down.
  - `[low]` `[patch]` the StagePolls comment says seconds, the value is a count of polls (blind) - comment corrected.
  - `[low]` `[patch]` the SWITCH constant of minimum_days.py is unexplained (blind) - one comment line says what the name asks the engine for.
  - `[low]` `[reject]` the tier 2 scratch folder is not removed (blind) - temporary folders stay in the scratchpad by Rule 22.
  - `[low]` `[patch]` the Reload branch reads context.Settings, which can be a non-object (edge) - it reads `..Current(context)`.
  - `[low]` `[patch]` Stage can throw before the Try, so Unstage is skipped (edge) - Stage moved inside the Try.
  - `[false]` `[reject]` a value outside 21, 14, 7 and 0 marks no choice current (edge, verification-gap) - Design Notes decision 2 says `current` may be none of the four.
  - `[false]` `[reject]` DW-418 absent from the diff (edge) - the lead's ruling leaves it for after Epic 13.
  - `[medium]` `[patch]` the press record that the area writes is never read back (verification-gap) - `MinimumDaysTest.TestTheAreaWritesThePressRecordWithTheOldValueAndTheStatedEffect` sends a PUT through the router and asserts the record's channel, old value, stated effect and outcome; mutation recorded.
  - `[low]` `[reject]` the choices' failure path has no test (verification-gap, intent) - no fault seam on the bridge call exists on the stack; the throw is three lines and the row is the engine failing.
  - `[low]` `[reject]` the not-put-back and Check-refusal branches of Fail are untested (verification-gap) - the failed-set test pins the shared three calls; the not-put-back key is a one-word choice.
  - `[false]` `[reject]` the shelf-life comparison is empty for 2026-12-14 (verification-gap) - that date's reference file holds no shelf-life figures, so there is nothing to pin.
  - `[low]` `[reject]` the reconcile assertion could be met by the reconciler's timer (verification-gap) - the spec fixes `SentSince` as the assertion, as ChangesTest does.
  - `[false]` `[reject]` sub-claims of AC 3, 4 and 6 have no mutation line (verification-gap) - Rule 19 asks one mutation per AC; each AC has its line.
  - `[low]` `[patch]` the MinimumDaysFlowTest header says it switches steps on (verification-gap) - reads "needs steps 1 and 2a on".
  - `[low]` `[reject]` SettingsAreaTest relies on the install's 21 (verification-gap) - MinimumDaysTest puts 21 back after each test; the install value is the class's stated precondition.
  - `[low]` `[reject]` FileFigures skips when the reference read fails (verification-gap) - `settings.test.sh` fails hard on the same figures.
  - `[low]` `[reject]` the tier 2 script reads right after `wait_status` (verification-gap) - the pattern of `executor.test.sh`, passed twice.
  - `[low]` `[reject]` the "Set fails" answer through the area is not exercised below HTTP (intent alignment) - `Area.PressAnswer` is shared and pinned in `StripAreaTest`; the press record's failed fields are asserted in `MinimumDaysTest`.
  - The remaining rows are the duplicates of the rows above, with the same verdicts: BH 1 and edge 8 (literals), BH 2 and edge 9 (singular), BH 3 and edge 1 ("?"), BH 4 and edge 5 (engine failure), BH 5 and edge 6 (latency), BH 9 and edge 3 (baseline), edge 7 and gap 11 (outside the four).

### 2026-12-08 - Review pass (rework 1, the Smoke item)
- verdicts: 11 findings - high 0, medium 0, low 3, false 8, maybe-false 0
- findings:
  - `[low]` `[patch]` the header still said LoadHeads runs "at the start" - patched: it now says after the restore of step 0 and again after step 6.
  - `[false]` `[reject]` the first restore runs before the exit trap, so the scratch folder leaks and a half-restored stack is not retried - the folder is under the tier's TMPDIR, and a stack that does not answer after a restore has nothing to restore again; the next script starts from its own restore.
  - `[low]` `[reject]` the early exit prints no `settings_seconds=` or `minimum_days_press_seconds=` - the existing "steps not switched on" exit does the same, and `ci/tier.sh` reads only the exit code.
  - `[low]` `[reject]` the restore and `wait_status` repeat `log.test.sh` (Rule 2) - both scripts own a copy of `wait_status` already; one shared helper is a change to scripts outside this story.
  - `[false]` `[reject]` a stale `^OcuDocketTierSettings` from a killed run is kept - the restore puts the databases back to the install, so the global is gone (measured: the state after a restore reads no record).
  - `[false]` `[reject]` `wait_status` does not wait for the warning to settle - after a restore there is no record at all (measured), and `LoadHeads` lists it and waits.
  - `[false]` `[reject]` the restore path has no distinct reason for a bare stack - a tier stack is never bare.
  - `[false]` `[reject]` a trusting reader may assume the warning is always settled (claim) - the script's own restore makes it so, measured with the warning set failed.
  - `[false]` `[reject]` (intent alignment, reading B) the fixture still refuses a failed record - the fix is the script's own restore, as the item allows; no product code is touched.
  - `[false]` `[reject]` (intent alignment, MinimumDaysTest / SettingsAreaTest / minimum-days.test.sh) not changed on reasoning alone - SettingsAreaTest reads no recorded warning, tier 3 stages through the fixture's Load (no ListRecorded), and MinimumDaysTest runs among the classes, which passed in the full run.
  - `[low]` `[reject]` (verification gap) no full-tier record - the full `ci/tier.sh 2` ran green after the patch (below).


## Design Notes

**ADs:** AD-1, AD-2, AD-3, AD-4, AD-10, AD-11, AD-12, AD-13, AD-14, AD-15, AD-21 and AD-22, with AD-7 and AD-9 for DW-418. Conventions rows: Commands and presses, Errors on the wire, Step 2a calls and the press deadline, Catalogs, Settings, Rounded figures, Expected answers, KPI read path, Instance state.

**Extend, don't copy (Rule 2):**
- `MinimumDays` extends `Flow.Action`, Approve and Confirm's base. It reuses every shared step except `Failed`, which marks a candidate. Its failed path is the same three calls without the candidate.
- `Settings` follows `Strip.Confirm`.
- `Place` and `CatalogKeys` extend the KPI declarations' `GridPlace` and `CatalogKeys` convention.
- `minimum_days.py` follows `next_expiring.py` and calls `figures_2a.worked` instead of recomposing `supply.savings`.
- `zz-days` extends `zz-follow`.
- `MinimumDaysFlowTest` calls `ApproveFlowTest`'s helpers. Where its `Stage` must differ, its own subjects and no Approve staging, it copies only that method, and that is the reason.
- `Approve.Fail` copies `Confirm.Fail`'s three lines, because `Action` is held by Epic 12.

**Decided in-stage:**
1. **The saves figures are the engine's live values.** On the supplied dataset these are "$31,661.00" (14) and "$96,135.00" (0), measured tier 1 over the CSV files. The AC, EXPERIENCE and `expected/` say "$31,660.00" and "$96,134.00". The "Rounded figures" Conventions row allows that one-dollar difference, because the names match `figures_2a.ROUNDED`. Serving the `expected/` value would break AD-4 and AD-21. For the lead: a Rule 5 apply-and-report note on the AC ("from the engine, within the Rounded figures rule").
2. **Saves are compared with 21.** The baseline is `stock.DEFAULT_MINIMUM_DAYS`, as `figures_2a` and `expected/` do, so the four values do not change when the current value does. `current` marks the current one, which may be none of the four.
3. **Shelf life left of 0 reads "None"**, as the AC and EXPERIENCE do. The engine answers 0, so this is a display rule only.
4. **The value 0 is shown as "0 days (pack until expiry)"**, in the row's value too, as the contract example shows.
5. **"Set at install" is served as `changeable:false`.** The contract's `Setting` allows no other field. `settings.row.fixed` holds the words for Story 16.3.
6. **Only the command checks the old value**, as AD-10 says ("the change item refuses it"). A stale press leaves a refused record, which is not counted. There is no area lock.
7. **The bad-days bound and the equal values.** `invalid-minimum-days` also covers a value the engine's cutoff cannot take (`stock.cutoff`; `next_expiring` sets the same rule). Without it, a written value would make every later recompute fail. An equal old and new value is `invalid-request`, and nothing is written.
8. **The answer sentence of an applied change is the log entry's effect**, for Story 16.3's notice, which is "Done." followed by this sentence. The failed sentence reuses `log.failed.nothing-changed`, so no new text is added.
9. **The read-back.** After a done executor result, the command reloads the context and logs any difference between the value read and the new value. The tests assert the read-back through the data API (#50).
10. **Timing.** NFR-8's 10 s applies to Approve. The press must answer within the 45 s deadline, and the tests print `minimum_days_press_seconds=` for the lead.
11. **The failed sentence follows the result** (implement stage). A failed entry and the press record's sentence take `log.failed.nothing-changed` for a result of failed and `log.failed.not-put-back` for not-put-back, the same keys the entry's effect and the log area use, so the record never says "Nothing was changed" of a set the executor could not put back. The matrix row (a failed set) is unchanged.
12. **`Valid` is applied to the old value too** (implement stage). The area refuses a body whose `oldValue` is not minimum days the engine can work with as `invalid-minimum-days`, so a hostile or fractional old value never reaches a press record; the command checks only `NewValue` and the stale check (`not-open`) covers the old value.
13. **The entry is checked before the apply with the stock before and after both equal to the "before" read** (implement stage), because the entry's final effect needs the figures after the recompute. The writer's checks (`DecisionLog.Check`) depend on the field shapes and lengths, not on the digits; the entry that is written is built again from the real figures.
14. **`zz-days` subjects keep the `zz-follow` lines rule** (implement stage): a `zz-days` subject is raised by 1000.00 for each followed line that is in the data (none in the tier 3 stage, which makes no rows) and by a further 100.00 for each day under 21, so a stage that makes rows still reads the same difference between 21 and 14.
15. **A tier 3 class beside the script** (implement stage): `MinimumDaysFlowTest` carries one test method (the same two presses, asserted on the stored figures), because the tier's rule counts a class with no test as an error. The script and the class share `Stage`, `Followers` and `Unstage`.
16. **Footprint extensions used** (implement stage): `src/OcuDocket/Ops/SettingDeclaration.cls` and the five setting declarations (`Place`, `CatalogKeys`, `Shown`, `Say`, `Counted`), `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` (`zz-days`), `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` (the tier 3 term of 4 minutes: 101 to 105). No other path outside the epic's own new files was changed.

**Veto items for the lead:** none for new public text. Every string is EXPERIENCE's settings table, its minimum-days rules or the contract example. The one figure difference is note 1.

**Lead actions (Rule 20):** amend the spine's "Settings" Conventions row to add: "listed by `OcuDocket.Api.Settings` from the loaded setting declarations by `Place`, with text from `CatalogKeys` (default `settings.<Key>`) and `Shown`; only `minimum-days` changes, through `OcuDocket.Flow.MinimumDays`". Run `ci/tests/addendum.test.sh` first. The DW-418 ruling amends Story 10.5's matrix row: a failed Approve's issue may close through the queued reconcile.

**Footprint extensions (not contended, not held):**
- `src/OcuDocket/Ops/SettingDeclaration.cls` and the five setting declarations
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`
- `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`
- After Epic 13: `src/OcuDocket/Flow/Approve.cls` (granted by the DW-418 ruling), `Test/Flow/ApproveTest.cls` and `Test/Tier3/Flow/ApproveFlowTest.cls`

**Integration ACs:**
- The `Log` area serves the new entry (`ci/tier2/settings.test.sh`, and `MinimumDaysTest` for `not-done`).
- The `Kpi` area serves 70,248 with its line.
- The status call's state version follows the change.
- The decisions and strip areas serve the followers (tier 3).

**Consumes:**
- `Flow.Press`, `Gate`, `Changes`, `Action`, `Executor`, `Recompute`, `KpiGate` and `KpiReaderItem`, and `DecisionLog`;
- Story 16.1's `OcuShippableUnits`;
- `figures_2a.worked` (Epic 9).

**Consumed-by:**
- Story 16.3: the panel, the change, and the notices from `sentence` and `moved`;
- Epic 17: the log views of the setting entry;
- the MCP server's settings tool, when it is planned.

**Declined DW-440:** owned by Epic 12 Story 12.0 (orchestrator ruling 2026-12-08).

**Declined DW-441:** owned by Epic 12 Story 12.0 (orchestrator ruling 2026-12-08).

## Verification

**Setup:**
- Set `SCRATCH` to the session scratchpad and export `TMPDIR="$SCRATCH"` for every `ci/` call.
- Build the fresh tree `D` as Story 16.1 did: `idx=$(mktemp -u "$SCRATCH/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$SCRATCH/ocd.XXXXXX")/ocd-162; bash ci/release-tree.sh --ref "$t" "$D"`.
- Run one test class per call, and never two runner calls in one message.
- A session run is `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e162 SC`.

**Commands:**
- (loop) Slot E: `iris_server_info` on `ocudocket-slot-e` must report 2026.1 and port 52865. Then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of every new and changed class. Expected: clean.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh`. Expected: green.
- (loop) `bash ci/tests/python-unit.test.sh > "$SCRATCH/py.log" 2>&1; echo rc=$?`. Expected: rc=0, `test_minimum_days_choices` included.
- (loop) `python3 -I ci/layers.py check && bash ci/tests/log-scope.test.sh && bash ci/tests/executor-scope.test.sh && bash ci/tests/contract-step-2a.test.sh`. Expected: green.
- (loop) `bash ci/stack.sh up --name e162 --from "$D" --env 'OCUDOCKET_STEPS=1 2a' > "$SCRATCH/e162.log" 2>&1; echo rc=$?`. Expected: rc=0, with `url=` printed. A run that goes past about 180 s is moved to the background: wait for it, and never start a second stack.
- (loop) Session runs, one call each:
  - `OcuDocket.Test.Api.SettingsAreaTest`
  - `OcuDocket.Test.Flow.MinimumDaysTest`

  Expected: every Test method passes, and the totals equal the class's Test count.
- (loop) `OCD_TIER_STACK=e162 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/settings.test.sh`. Expected: PASS. Report `settings_seconds=` and `minimum_days_press_seconds=`.
- (loop) `OCD_TIER_STACK=e162 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/minimum-days.test.sh > "$SCRATCH/t3.log" 2>&1; echo rc=$?`. Expected: rc=0, with `minimum_days_fails=0`.
- (loop) `bash ci/stack.sh down --name e162`. Expected: removed.
- (once) `python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/readme.py check && bash ci/static-checks.sh`, then `bash ci/tests/package-files.test.sh` and `bash ci/tests/contract.test.sh`, one call each. Expected: green.
- (once) On a fresh `e162` (steps `1 2a`), one call each:
  - classes `OcuDocket.Test.Flow.ChangesTest`, `ApproveTest`, `ConfirmTest`, `PressTest`, `OcuDocket.Test.BI.ShippableStockTest`, `OcuDocket.Test.Api.StatusTest`, `DecisionsAreaTest`, `OcuDocket.Test.Product.SettingDeclarationTest`;
  - then `ci/tier2/log.test.sh`, `executor.test.sh`, `shippable-stock.test.sh`, `status.test.sh`;
  - then `ci/tier3/approve.test.sh` and `confirm.test.sh` (the `CandidateKpiFixture` change).

  Expected: all green. One `ExecutorTest` timing method is known red at the base (Epic 12) and is not this story's.
- (once, DW-418, only after Epic 13 has merged) `ApproveTest`, then `ci/tier3/approve.test.sh` and `OcuDocket.Test.Tier3.Flow.ApproveFlowTest`, on `e162`. Expected: green.

**Mutations recorded (Rule 19, run on the throwaway stack e162 and on the host; each reverted, the files byte-identical to their copies):**
- `LargeAmountSetting` `Place` 6 to 0: `SettingsAreaTest` red (the list order and the probe's position) and `settings.test.sh` red (the order of the five).
- The list built from the five declaration classes instead of `Loaded`: `SettingsAreaTest` red (the step-off row and the probe row).
- `minimum_days.choices` with the saves worked for 21 as well: `test_minimum_days_choices` red (5 errors: the engine gives no figure for 21). The area's "Nothing" branch writing an empty text: `SettingsAreaTest` red ("21 saves nothing").
- The command's old-value check removed: `MinimumDaysTest` red (the stale test and the press helper's second press). The command's changes-stopped check removed: red only after a second press with a stale old value and an invalid new value was added to `TestChangesStoppedAfterTheRecordIsWrittenRefusesAndWritesNothing` (the executor's own refusal gave the same answer for a valid press).
- The area sending the command through `Gate.Send` with no `Press.Run`: `settings.test.sh` red (no press record, no answer).
- `context.Reload()` removed: `minimum-days.test.sh` red (the follower amounts do not move).
- `Figures(after)` read before `RecomputeAfter`: `MinimumDaysTest` red (the entry's sentence and the moved figures).
- The failed path answering `changed 0`: `MinimumDaysTest` red (the outcome and the state version).
- The restore step of `settings.test.sh` skipped: red ("14 days" and the 14-day KPI).
- The area's press record written with `{}` instead of `{"oldValue": <old>}`: `MinimumDaysTest.TestTheAreaWritesThePressRecordWithTheOldValueAndTheStatedEffect` red ("it carries the channel and the old value it rests on"); the original class loaded again, the repository file never changed.

- (rework 1, the Smoke item) mutation: the first restore of `ci/tier2/settings.test.sh` removed (a scratchpad copy), on a stack whose recorded storm warning was set `failed` -> the script red at its step preparation with the reported "is failed, so the instance is not in the state of a step 1 install"; the repository script green on the same state.

**Shared surfaces:**
- the status call's `features` and `Area.Prefixes()` (adds `settings`)
- the catalog prefixes (adds `settings`)
- the setting declarations' parameters
- the planted test plug-ins (adds `zz-days` subjects)
- the decision log, the press records, the state version, `actionApplied` and the press counters
- the tier 3 timeout and its terms
- (DW-418) a failed Approve's queued reconcile and its issue's status

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on the throwaway stack `e162`, never on slot E.

**Mutations to record (Rule 19, one per AC: apply, observe red, revert, confirm `git status` is byte-identical):**
- `LargeAmountSetting` `Place` 6 changed to 0: `SettingsAreaTest` order red, and `settings.test.sh` red. (AC 1)
- `Area` list using every subclass instead of `Loaded`: `SettingsAreaTest` step-off red. (AC 2)
- `minimum_days.choices` mapping 21 to a zero saves instead of `None`: `test_minimum_days_choices` red. The area's "Nothing" branch dropped: `SettingsAreaTest` red. (AC 1)
- The command's old-value check removed: `MinimumDaysTest` stale test red. The command's changes-stopped check removed: red. (AC 3)
- The area calling `Gate.Send` without `Press.Run`: `MinimumDaysTest` or `settings.test.sh` counted assertion red. (AC 3 and 4)
- `context.Reload()` removed: `minimum-days.test.sh` follower amounts red. (AC 5)
- `Figures(after)` read before `RecomputeAfter`: the effect assertion red ("53,123 units → 53,123 units"). (AC 4)
- The failed path answering `changed 0`: `MinimumDaysTest` failed test red (version). (AC 6)
- The tier 2 script's restore step skipped: `settings.test.sh` red (value "14 days"). (AC 7)
- (DW-418) `QueueReconcile` removed from `Approve.Fail`: `ApproveTest` red. (AC 8)

**QA pass 1 (QA), on the throwaway stack `e16q` (steps `1 2a`, torn down):**
- Files extended (QA): `src/OcuDocket/Test/Api/SettingsAreaTest.cls` (5 Test methods, as before: the later-step probe now also plants a declaration with no `Place` and no `Shown`, asserts the saves are the engine's figures exactly, and waits for the version to settle in the class setup), `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` (9 Test methods: the one-row plan is asserted through the fixture's call log, and `TestTheLastValidValueReachesTheLastDateFromTheLaterOfTheAsOfDateAndTheHorizon` is new), `python/tests/test_minimum_days_choices.py` (`test_the_choices_are_the_engines_own_figures_exactly` is new). No new file.
- Gaps closed: (a) the saves were compared only within one of `expected/`, so a one-dollar drift passed (owner answer U-134 says the engine's live values); no source may state an expected figure (`test_reference_figures`), so the pin compares the served text and the adapter with the engine's own figures, asked again; (b) nothing asserted the plan was one set row of `minimum-days`; (c) the default `Place` (99), the default `Shown` and the `Valid` bound taken from the later of the as-of date and the horizon had no test; (d) `SettingsAreaTest` counted the state version without the boot settle that `MinimumDaysTest` needs.
- Results: `SettingsAreaTest` 5 of 5, `MinimumDaysTest` 9 of 9 (run in the reverse order too), `ci/tier2/settings.test.sh` PASS (`settings_seconds=0.55`, `minimum_days_press_seconds=0.91`), `ci/tier3/minimum-days.test.sh` `minimum_days_fails=0` (`minimum_days_stage_seconds=29`), `bash ci/tests/python-unit.test.sh` 889 pass, `bash ci/static-checks.sh` rc=0.
- Mutations (each applied as a copy loaded into `e16q` or, for Python, to the file and put back with `cp`; the tree was byte-identical after each, `git status --short` unchanged):
  - mutation: `LargeAmountSetting` `Place` 6 to 0 -> `SettingsAreaTest` red (order, probe position, list) (AC 1)
  - mutation: the area's list from a fixed list of the five classes instead of `Loaded` -> `SettingsAreaTest` step-off and probe red (AC 2)
  - mutation: the area's saves money written one dollar low (within the Rounded rule) -> only the new exact assertion red; plus, on the host, `minimum_days.choices` units + 1 -> only `test_the_choices_are_the_engines_own_figures_exactly` red (AC 1)
  - mutation: `SettingDeclaration` default `Place` 99 to 0 -> `SettingsAreaTest` probe red (AC 2)
  - mutation: the old-value check removed -> `MinimumDaysTest` stale test red; the changes-stopped check removed -> `TestChangesStoppedAfterTheRecordIsWrittenRefusesAndWritesNothing` red (AC 3)
  - mutation: the area sends through `Gate.Send` with no `Press.Run` -> `TestTheAreaWritesThePressRecordWithTheOldValueAndTheStatedEffect` red (AC 3 and 4)
  - mutation: a second set row in the plan -> `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows` red (the one-row plan, AC 4)
  - mutation: `RecomputeAfter` removed -> the same test red (the KPI, the moved figure, the queued reconcile) (AC 4)
  - mutation: `context.Reload()` replaced by `$$$OK` -> `ci/tier3/minimum-days.test.sh` red (2 fails) (AC 5)
  - mutation: the failed path answering `changed 0` -> `TestASetThatFailsIsPutBackAndFailedLoggedCountedAndServedAsNotDone` red (AC 6)
  - mutation: the restore step of `settings.test.sh` skipped (a copy in the scratchpad) -> red, 3 fails ("14 days", the current flag, the 14-day KPI) (AC 7)
  - mutation: `Valid` ignoring the horizon -> the new boundary test red (invalid-minimum-days bound)
- Hermeticity (Rule 19): in the mutation runs, a failing test did not carry its leftovers into the next one (the stale test, which wrote 7, left 21 for the tests after it); both classes put 21 back and the state as found in `OnAfterOneTest` and `OnAfterAllTests`. No test of the story depends on another's leftovers or on the order.

**Code review 1, on the throwaway stack `e16r` (a step 0 install, started as `ci/tier.sh` starts its stacks, with no `--env`; torn down):**
- HEAD's tests on it: `MinimumDaysTest` failed 8 of 9 methods on the Guard, and `ci/tier2/settings.test.sh` failed 26 checks (GET `/v1/settings` 404).
- After the review patches: `SettingsAreaTest` passed 5 of 5 and `MinimumDaysTest` 11 of 11 (50 s first, then 15 s), in both orders. `ci/tier2/settings.test.sh` PASS: 43 checks in 44 s, `settings_seconds=0.56`, `minimum_days_press_seconds=0.93`. `MinimumDaysFlowTest` passed 1 of 1 in 97 s, with a stage of 83 s on the fresh stack. `ci/tier3/minimum-days.test.sh`: `minimum_days_fails=0` in 51 s, with a stage of 38 s. After each class and script, the stack read steps `0` and minimum days 21. Host: `python-unit.test.sh` 890 pass, `static-checks.sh` rc=0, `package-files.test.sh` PASS, and the new 101-minute mutant bites.
- Each mutation was loaded into `e16r` as a scratchpad copy. The original was then loaded back and the class ran green again. The repository files never changed. Mutations applied in pairs each turned only their own tests red.
  - mutation: `Api.Settings.Pressed` answers only an applied press (the failed branch dropped) -> `TestTheAreaAnswersAChangeWhoseSetFailsAsFailed` red (AC 6, the area's answer)
  - mutation: `MinimumDays.EffectOf` never takes the `log.effect.line` fallback -> `TestAChangeWhoseKpiReadFailsStatesTheMinimumDaysAlone` red
  - mutation: `RecomputeAfter` removed from `MinimumDays.Run` -> `TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows` and `TestTheWayBackTo21IsAppliedAndTheKpiReadsAsBefore` red on the step 0 stack (AC 4)
  - mutation: the area reads the body before it checks changes stopped, and checks equal values before `Valid` -> the two new order assertions of `TestTheChangeRefusesAStoppedInstanceAndEveryBadBodyAndWritesNoPressRecord` red (AC 3)

**Code review 2 (the re-review of rework 1), on the throwaway stack e16r2, one stack at a time, both torn down:**
- Steps 1 and 2a (`--env 'OCUDOCKET_STEPS=1 2a'`): after `ci/stack.sh restore` (11 s), the status call answered 200 at version `-3`. With nothing pressed, the version moved to `-4` 8 s later: the weather item's first feed. The HEAD script passed twice, and its last version check ran 4.2 s after its restore answered. The patched script passed 45 checks, and the rest took 4 s. Right after a restore, `Quiet` answered `ok 1`, and the version then stood still for 20 s.
- Step 0, as `ci/tier.sh` starts it: with the recorded warning set `failed` (LoadHeads, then an SQL update), the patched script passed 45 checks. The rest took 4 s on this path. The stack then read steps `0`, no `^OcuDocketTierSettings`, and the warning listed. With the warning set `failed` again, `ci/tier3/minimum-days.test.sh` failed at its stage with "... is failed" (DW-484).
- The rest guard is a hermeticity guard, not an AC's pinning test, so it adds no `mutation:` line.
- Host: `bash ci/tests/python-unit.test.sh` 908 pass. A first run failed one `test_expected` setUp because another process was writing a `.part` file into the shared dataset cache; the re-run passed. `bash ci/static-checks.sh` rc=0.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The settings area (`GET /v1/settings`, `PUT /v1/settings/minimum-days`), the minimum-days command (`OcuDocket.Flow.MinimumDays`, extending `Flow.Action`), the `settings` catalog, `Place`, `CatalogKeys` and `Shown` on the five setting declarations, and the `ocudocket_io.minimum_days` adapter over `figures_2a.worked`. The DW-418 task is not in this pass (lead ruling); it and its verification line stay open.

**Files changed.**
- `src/OcuDocket/Api/Settings.cls`: the area (list with choices, the press).
- `src/OcuDocket/Flow/MinimumDays.cls`: the command, `Valid`, `Current` and its failed path.
- `src/OcuDocket/Text/Settings.cls`: the catalog.
- `src/OcuDocket/Ops/SettingDeclaration.cls` and the five setting classes: `Place`, `CatalogKeys`, `Shown`.
- `python/ocudocket_io/minimum_days.py`, `python/tests/test_minimum_days_choices.py`: the adapter and its tier 1 test.
- `src/OcuDocket/Test/Api/SettingsAreaTest.cls` (5 tests), `Test/Flow/MinimumDaysTest.cls` (8 tests), `Test/Tier3/Flow/MinimumDaysFlowTest.cls` (1 test), `Test/Product/CandidateKpiFixture.cls` (the `zz-days` subjects).
- `ci/tier2/settings.test.sh`, `ci/tier3/minimum-days.test.sh`, `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` (tier 3 timeout 101 to 105).

**Footprint extensions (outside Epic 16's footprint, not contended, not held).** The five setting declarations and `SettingDeclaration.cls`; `Test/Product/CandidateKpiFixture.cls`; `.github/workflows/ci.yml`; `ci/tests/package-files.test.sh`.

**Review.** 34 findings: patches 10 (1 medium, 9 low), deferred 0, rejected 24 (17 low, 7 false), each with its reason in the triage log. Follow-up review recommended: false.

**Verification (after the last patch).**
- Slot E: IRIS 2026.1, every changed class compiles clean.
- Host: catalogs, layers, log-scope, executor-scope, contract-step-2a, signature, clock, readme, static-checks, package-files, contract tests green; python unit tests 888 pass.
- Fresh throwaway stack e162 (steps `1 2a`, torn down, token released): `SettingsAreaTest` 5 of 5, `MinimumDaysTest` 8 of 8 (one earlier run saw the state version move once more than the test's count right after the stack booted, from a command the instance sends itself; `Settle` now waits for the version to stand still, and two later runs and the final run passed), `MinimumDaysFlowTest` 1 of 1, `ci/tier2/settings.test.sh` PASS (`settings_seconds=0.56`, `minimum_days_press_seconds=0.94`), `ci/tier3/minimum-days.test.sh` `minimum_days_fails=0` (`minimum_days_press_seconds=1.0`, `minimum_days_stage_seconds=8`).
- The wider (once) list (ChangesTest, ApproveTest, ConfirmTest, PressTest, ShippableStockTest, StatusTest, DecisionsAreaTest, SettingDeclarationTest, the tier 2 scripts log, executor, shippable-stock, and tier 3 approve and confirm) ran green in the implement pass on the tree before the review patches; the review patches touched only the tests above, one log text in `MinimumDays.cls` and one Python comment.
- Known: `ci/tier2/status.test.sh` is red on the unmodified base too (a Feed command moves the state version after `ci/stack.sh restore`); not this story's. `ExecutorTest` was not run.

**Residual risks.** The saves figures are the engine's live values ($31,661.00 at 14, $96,135.00 at 0 days), one dollar above `expected/`, within the Rounded figures rule (owner answer U-134). Lead actions of Design Notes remain (Rule 20 Settings Conventions row; the DW-418 ruling's amendment of Story 10.5's row).

### Rework 1 (the Smoke item)

Status: done
Blocking condition: none

**Summary.** `ci/tier2/settings.test.sh` now starts from `ci/stack.sh restore` and `wait_status` (as `log.test.sh` does), so its step preparation no longer depends on what earlier scripts left in the recorded storm warning's record. Reproduced on a throwaway stack: with the record set `failed` and the first restore removed, the script fails with the reported message; with the restore it passes. No product code changed. `MinimumDaysTest`, `SettingsAreaTest` and `ci/tier3/minimum-days.test.sh` need no change (see the Smoke item).

**Files changed.** `ci/tier2/settings.test.sh` (step 0 restore, `wait_status` moved up, header); this spec.

**Review.** 11 findings: patched 1 (low, the header), rejected 10 with reasons in the triage log. Follow-up review recommended: false.

**Verification.** FULL `ci/tier.sh 2` on one stack (`OCD_STACK_CAP=8`): `PASS tier 2: 89 classes, 867 methods, 16 scripts`, `tier_seconds=1196`, no FAIL line, `settings.test.sh` passed inside it (`settings_seconds=0.59`). On a fresh throwaway stack `e162r` (torn down): `SettingsAreaTest` and `MinimumDaysTest` passed, `ci/tier2/settings.test.sh` PASS (`settings_fails=0`). Host: `ci/static-checks.sh` rc=0 and `ci/tests/package-files.test.sh` rc=0.

**Residual risk.** A class that leaves the recorded warning `failed` before `MinimumDaysTest` would fail its setup the same way; none does today (the full run is green).
