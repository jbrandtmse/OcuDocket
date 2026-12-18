---
title: "Story 26.4: Test the step 3 decisions across each other's approvals"
type: 'feature'
created: '2026-12-14'
status: 'done'
baseline_revision: '0e25022e0dbb317fe5b71dada9fd0611b4e7a731'
baseline_commit: '0e25022e0dbb317fe5b71dada9fd0611b4e7a731'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-26-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      MoveSuppliersPlanTest.TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier fails on a fresh stack at the base revision, on "the product's synchronization took the delivered shipment into its cube".
    evidence: |-
      The implement stage loaded the HEAD sources of the class (reload --ref HEAD, no change of this story) on stack s264 and it failed the same way at line 731. The other 15 tests of the class pass. Story 25.3 saw the same assertion go red only under its ProductTasks.Synch mutation, so the product's cube synchronization is time or state dependent on the stack. Not caused by Story 26.4, which changes no product or kind code.
    location: >-
      src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls:731
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The step 3 decisions are proven kind by kind. No stack test approves order short parts and move suppliers in both orders, serves the move-suppliers reason through the real `OcuDocket.Flow.Shape` after the full order (DW-655), checks which shipments short today chases as of December 14 (R-8), or approves "Order nothing" in the late shape with its gone path (R-9). The tier 1 test of the full order builds its created rows without `RequestShipDate` (F-3). "Short by" is read from `partNNN.full` (F-5). No executor test sees the product itself refuse a write (F-4). The four step 3 list tests copy seven helpers (DW-621). Three list tests and three plan tests leave the chase job unquieted (Epic 25 F-3). The Story 32.1 race was measured before its review patches (A-9).

**Approach:** Add one abstract base, `StepThreeCase`, that holds the copied helpers and quiets the other step 3 decisions and jobs. `DecisionPlanCase` quiets them the same way. Move the list tests onto the base. Then add the cross-approval tests: tier 1 Python where the rules core decides, and tier 2 on a throwaway stack, where plans are applied through the executor (AD-22). Run `ReraiseRace` once as a measurement. Only tests and one README part change.

## Boundaries & Constraints

**Always:**
- Every expected figure is read at run time from `expected/supplied/<date>/*.json`. State-dependent values come from the engine through a planted probe or the bridge. This covers the newly short part with its units and day, the lines on order with the chosen supplier, the value left with the unreliable suppliers, and the overdue shipment uids. No figure, uid, count or date is typed in a test (AD-21; owner answer U-200: whole units, no tolerance).
- A tier 2 test applies each plan through the executor (`OcuDocket.Test.Flow.ExecutorFixture`, with no fault switch set). It gets the plan through `DecisionPlanCase.PlanOf`, called on the kind's own plan test class. This is the AD-22 tier 2 form. The press, the gate and the issue flow stay pinned by each kind's own plan test and by tier 3. The exception is R-9, which reuses the existing press paths. Every write is put back and read back (#50) by the test that made it. Each test passes on a fresh stack in either order.
- Every class or method that `##class(<list test>).<helper>` calls today still resolves, by inheritance, under the same name and as a ClassMethod with the same formal spec. The callers are `DecisionPlanCase`, `ReraiseTest` (held), `ReraiseRace`, `MoveSuppliersPlanTest`, `OrderShortPartsPlanTest`, `ShortTodayPlanTest` (held), `ShortTodayChaseTest` and Epic 34's open `ReraiseTest` edit. No method overrides a base method under the same name with another formal spec.
- These are product targets. If a measurement differs, HALT `blocked` with the measurement, and never adjust data or a test (common.md, U-210 (4)):
  - The December 11 and 14 figures stay byte-identical. `git diff --stat -- expected` stays empty.
  - The README's numbers do not change.
  - After the recommended move, no tested state finds a newly short part.
- If a test shows a product defect, set the spec `blocked` with the evidence and change no product code. A change to a merged kind is the lead's to rule.
- One throwaway stack at a time. Run `docker compose ls -a | grep ocd-epic-26` and get no output before every `up`. Writes go only to stacks that `ci/stack.sh` starts.

**Never:**
- No edit to a held file (`held-files.txt`, 165 paths, refreshed 2026-12-14T00:35Z). This includes `ExecutorTest.cls`, `CandidateKpiFixture.cls`, `ShortTodayPlanTest.cls`, `ReraiseTest.cls`, `ShippingRuleCase.cls`, `ci/tier.sh`, `ci/stack.sh`, `ci/install-tier/log.sh`, `python/tests/test_readme_order_short_parts.py` and `src/OcuDocket/Flow/{Approve,Reconcile}.cls`. The exception is `docs/readme/39-order-short-parts.md`, and only once the lead records the grant under Design Notes "Lead rulings".
- No product change. Nothing changes in `python/ocudocket/**`, `python/ocudocket_io/**` (probes are planted at run time and never committed there), `src/OcuDocket/{Flow,Api,Text,Ops,Product,Store}/**`, `contract/`, `web/` or `expected/`.
- No new tier 3 script and no browser spec. The full tier 2 and tier 3 runs are the lead's.
- Never raise the pool size of "Run Issue Analysis" (#59).

## I/O & Edge-Case Matrix

The states in the table:
- **F** is the fresh state: steps `0 1 2a 3`, as of the install's 2026-12-11, restored before each class.
- **A1** is F with order short parts' `full-order` plan applied.
- **A2** is A1 with move suppliers' `move-short` plan, asked again after A1, applied.
- **B1** is F with `move-short` applied.
- **B2** is B1 with `full-order`, asked again after B1, applied.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| BOTH ORDERS | F → A1 → A2, put back, then F → B1 → B2 (one test) | The `move-short` plan in A1 names the same row uids as in F (U-210). In A2 and in B2, the probe's lines on order with the chosen supplier are the same set, and that set holds every line of F's `move-short` plan. The probe's money at risk is `move-suppliers.move-short.after` in both. The probe's newly short list is empty in both. Every executor result is `done`. | A newly short part in A2 or B2: HALT `blocked` (U-210 (4)) |
| SERVED REASON (DW-655) | A1 | The probe's newly short list is not empty (the kind names its first part, `lateness.new[0]`). `Shape.ItemOf` of the move-suppliers candidate, as `ocudocket_io.recompute:run` works it on the stack, serves a `move-short` reason that starts with the catalog `move-suppliers.reason.newly-short` text rendered with the probe's first new short part: {newUnits} its units, {newPart} the catalog text of `move-suppliers.<part>.many` for it, and {newDay} its day in the shape's date format. The reason also holds `move-short.value` and `move-suppliers.money-at-risk` as dollars. On the supplied data this is U-219's sentence (90 Gingerbread Cookies (10 ct) on Sunday, January 31, 2027), never typed. | No error expected |
| OTHERS KEEP FIGURES (tier 1) | F and F + full order, as of 2026-12-11 and 2026-12-14; the created rows carry the reader's full column set | `stop_buying`, `shipping_rule` and `short_today`: `figures()` is equal before and after. `move_suppliers`: every figure is equal except `move-suppliers.lateness.new-short`, which is 0 before and above 0 after. That is the U-210 state, which BOTH ORDERS resolves. | No error expected |
| SHORT BY (A-2 b) | F | The second-part fact of `OrderShortPartsListTest` names `supply.part008.short` of `step-2a-engine.json`. README 39 line 3's two markers name `supplied/2026-12-11/step-2a-engine/supply.part00{8,4}.short`. The numbers stay 10,570 and 4,660, and `ci/readme.py check` passes. | A number that would change: HALT |
| PRODUCT REFUSAL (A-2 c) | A plan of 3 rows: (1) a `set` of one existing dataset row, (2) a `create`, (3) a `create` whose value the data API refuses and the executor's own check passes | A direct `DataApi.Create` of row 3's value is refused and leaves no row. `Apply` returns an error, with `result` = `failed` and `cause` starting `Row 3 (create ` with no `ERROR #`. The fixture's calls are rows 1, 2 and 3, then the put-back of 2, then 1. Every row reads as it did before: the canonical form for the set, `absent` for the creates. There are 0 journal rows, and changes are not stopped. | The test fails if the product accepts every candidate value (see Design Notes) |
| CHASE AT DEC 14 (R-8) | As of 2026-12-14; short today's `by-revenue` plan applied | Before: 0 shipments chased. After: the set of shipments with `ocuChasedTime` (SQL, and GET for each) equals the probe's set. The probe's set is the shipments on the way that carry `short-today.parts`' part and that `deliveries.is_overdue` marks. Its size is `short-today.part001.chased.shipments` and its units are `.chased.units`. Each mark is the apply instant. Put back: 0 chased, read back. | No error expected |
| LATE ORDER NOTHING (R-9) | As of 2026-12-21 (`OrderShortPartsLateTest.AsOf`) | The served labels: `order-nothing` holds `cautious` and `leave-as-is`, and `recommended` exactly when the served full order's amount ≥ the money at risk. `full-order` holds `recommended` otherwise. There is no `cautious` option. After order nothing's Approve: applied, settled, one log entry whose choice is the served order-nothing name and whose effect is `log.effect.nothing-changed`, and no new order or line. | No error expected |
| LATE GONE (R-9) | As of 2026-12-21 in `OrderShortPartsPlanTest`; order nothing pressed while `^OcuDocket.Test("gone")` is set | `ApproveGone("order-nothing")`'s failure shape. Purchase order and line counts are unchanged, and the journal is unchanged. The as-of is back at the class's own afterward. | No error expected |
| RACE (A-9) | Its own fresh stack, steps `1 2a 3`; `ReraiseRace.Run(3, 10)` ten times = 300 records | Each line is recorded and summed beside 32.1's figures (9 closes met, 9 raised again, 0 `failed_product`, in 300). The pass line is `failed_product`, `two_open_issues`, `uncompleted_left`, `stuck`, `task_errors` and `send_errors` all 0, and `reraised` ≥ `closes_met`. | Any other line: HALT `blocked` with the line, not fixed |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` holds copies of seven helpers: `Pass` 164-177, `Waits` 181-184, `AwaitTask` 189-200, `Figures(owner)` 101-110, `StateOf(uid)` 137-142, `IssueOf(uid)` 145-151 and `Records()` 154-159. It also has `Text(key)` 131-134. Its quiet calls are at 78-80, and it extends `Api.ShippingRuleCase`. `Figure(part, name)` 125-128 has its own spec, so it stays.
- `MoveSuppliersListTest.cls` has identical copies: `Figures` 98-107, `Text` 116-119, `StateOf` 153-158, `IssueOf` 161-167, `Records` 170-175, `Pass` 180-193, `Waits` 197-200 and `AwaitTask` 205-216. `QuietUids` is at 38. `Figure(name)` 110-113 stays.
- `OrderShortPartsCase.cls` (not abstract, extends ShippingRuleCase) has `StateOf` 77-82, `IssueOf` 85-91, `Pass` 96-109, `Waits` 113-116 and `AwaitTask` 121-132.
- `OrderShortPartsListTest.cls` has `Figures` 43-52, `Text` 61-64 and `Records` 77-82. Its quiets are at 35-37, and the "short by" check is at **126** (`..Figure("part008.full")`).
- `ChaseOverdueShipmentsCase.cls` (`[ Abstract ]`, the pattern for the new base) has no-argument variants: `Figures()` 99-108, `StateOf()` 184-189, `IssueOf()` 192-198 and `Records()` 201-206. It also has `Pass()` 209-215, which differs: a recompute and settle only, with no issue loop. `QuietUids` is at 29. `ChasedCount`, `ClearChased` and `ChasedSql` are reusable by class.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` holds `PlanOf(option, .answer)` 44 (ClassMethod: bridge `ocudocket_io.recompute:plan` on the live tables, for the class's `Kind`), `Press` 62, `OnAfterOneTest` 83, `EndAnalysis` 144, `Approve` 246, `GoneOf` 261, `ApproveGone` 287 and `Entries`/`Newest`. It has no `OnBeforeOneTest`. Its subclasses are ShortTodayPlanTest (held), OrderShortPartsPlanTest, MoveSuppliersPlanTest, StopBuyingPlanTest, ShippingRulePlanTest and ReraiseTest (held). The last three switch step 3 off, using `ShippingRuleCase`'s default `"0 1 2a"`.
- `src/OcuDocket/Test/Flow/QuietFixture.cls` has `Quiet(uid, kind)` 17, which writes a withdrawn OcuCandidate, and `Unquiet(uid)` 27, which is a no-op when the record is absent.
- `Api/ListsCase.cls` sets and restores `^OcuDocket.Config("asOf")` (34-35, 83-87). `Api/ShippingRuleCase.cls` (held, read only) writes `..#Steps` into `^OcuDocket.Config("steps")` (49, 66). `Recompute()` is at 294, and `Clean` deletes `RealUids` at 257.
- `OrderShortPartsPlanTest.cls`:
  - `ProbeFile`/`ProbeSource` are at 77/103. The probe is planted by `Rules.BridgeTest.WriteFile` at 143 and removed at 177. This is the pattern for a planted probe.
  - `ClearCreated` 249 deletes the `order-short-parts__all__*` rows. `Rules` is at 349.
  - The order nothing test is at 588, the gone test at 612 and the quiet calls at 217-219.
  - `RealUids` at 62 includes `short-today__PART016`.
- `MoveSuppliersPlanTest.cls` has `Remember(plan)` 252 and `Revert()` 267, which put the set rows back through `DataApi.Update`. It also has `Canons` 239 and `Snapshot` 353, all ClassMethods. Its own `##class(ExecutorTest).Canon` call at 460 is the precedent for calling a held test's ClassMethods.
- `OrderShortPartsLateTest.cls`: `AsOf` is 2026-12-21 at 20. The labels are typed at 161-162, in test 148. Test 178 checks the left-out cautious option. Test 197-214 does the order nothing POST through `Capture.Dispatch`. The quiets at 51-53 cover PART001 and PART004 only, and `RealUids` at 30 lacks `move-suppliers__all`.
- `ShortTodayChaseTest.cls` (extends `%UnitTest.TestCase`, `AsOf` 2026-12-14 at 15): one test, 26-88. It reads the rows and plan through the bridge with steps as arguments (92-97), and `KeyOf` SQL is at 113-133. Today it writes nothing.
- `ShippingRulePlanTest.cls` 32/98-108/89 has the other probe sibling (`zz_shipping_probe`, `tables.read(manifest.load(...), tables._iris_query)`).
- `src/OcuDocket/Flow/Executor.cls`:
  - `Apply(plan, at, .result, .cause)` is at 57, and writes go through `Product.DataApi`.
  - The check is in `Check`/`CheckRow` 181-232: types, op, object name, uid length, the existence of the row and of `supplierId`/`productId`/`purchaseOrderId`.
  - The numeric check is `Resolved` 376-400.
  - The cause is formed at 329: `Row k (op object uid) failed: internal`.
  - It does not check string length or required fields.
- `ExecutorTest.cls` (held, call only): `Canon` 126, `Calls` 162, `JournalRows` 97, `First` 67.
- `src/OcuDocket/Test/Product/SettingDeclarationTest.cls` 118-125 is the precedent for a product refusal (an OcuSetting uid over 50 is refused, `internal`, and no row is left).
- `Flow/Shape.cls` has `ItemOf(row, context)` 310, whose row holds the record's columns, `uid kind subject state detail`, with state `open`. The reason is formed at `OptionsOf` 721, and key placeholders by `Lay` 860-898. `Text/MoveSuppliers.cls` 64 is `move-suppliers.reason.newly-short`. `move_suppliers._option` 357-361 sets `newUnits`, `newPart` and `newDay`. `Flow/Recompute.cls` 38 calls the bridge `recompute:run`, and `ShapeTest.RowOf` 285 gives the row's columns.
- `python/tests/test_order_short_parts.py`:
  - `applied(data, operations)` 517-527 writes the mapped fields only. It has no `RequestShipDate` (`stop_buying.py:92` reads that key hard).
  - The test classes are `PlanTest` 578 and `MondayPlanTest` 830.
- `python/tests/test_move_suppliers_plan.py`:
  - `applied(data, plan)` 33-57 builds full-column rows, and `instant` follows it.
  - `plugin_plan` 557 and `after_full_order` 565 are the helpers to reuse.
  - `ApprovalOrderTest`/`ApprovalOrderMondayTest` 570-643 pin both orders at tier 1. `with_chosen` and `new_short` show what the probe mirrors.
- `python/tests/test_short_today_plan.py:166-180` is the overdue set the R-8 probe mirrors (`deliveries.supply_shipments`, `longest_delivery_days`, `on_the_way`, `is_overdue`).
- `docs/readme/39-order-short-parts.md` line 3 (HELD) has two markers, `order-short-parts.part00{8,4}.full`. The held test `test_readme_order_short_parts.py` counts markers by regex (68) and checks the owner set (78). Both still pass after the marker change, because `step-2a-engine` is already an owner.
- `src/OcuDocket/Test/Tier3/Flow/ReraiseRace.cls:1-20` is the measurement. Its doc says how to run it and what the pass line is.
- The one-class run form, used in specs 24-3:169 and 25-1:384: `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")' | bash ci/stack.sh session --name s264 SC`. Read `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` before and after.

## Tasks & Acceptance

**Execution (in this order):**
- `src/OcuDocket/Test/Flow/QuietFixture.cls`: add `Parameter StepThreeUids = "short-today__PART001 order-short-parts__all move-suppliers__all chase-overdue-shipments__all"`. Add `QuietStepThree(steps, open, Output quieted) As %Status`, which does nothing unless `3` is among the space-separated `steps`. It quiets every uid in the list whose kind (`$Piece(uid,"__")`) is not in `open`, then reads each one back as `withdrawn`. Add `UnquietAll(quieted)`. This is Epic 25 F-3.
- `src/OcuDocket/Test/Flow/StepThreeCase.cls` (new, `[ Abstract ]`, extends `OcuDocket.Test.Api.ShippingRuleCase`; not named `*Test`, so that `ci/tier.sh` does not run it):
  - Parameters: `Steps = "0 1 2a 3"`, `QuietStopBuying = 1`, `IssuePolls = 20`, `TaskPolls = 40` and `OpenKinds = ""`.
  - ClassMethods: `Pass(uid)`, `Waits(issue)`, `AwaitTask(uid)`, `Figures(owner)`, `StateOf(uid)`, `IssueOf(uid)`, `Records()` and `Text(key)`. Each is the identical body moved once.
  - `OnBeforeOneTest` calls `##super`, then `QuietStepThree(..#Steps, ..#Kind _ " " _ ..#OpenKinds)`. `OnAfterOneTest` calls `UnquietAll`, then `##super`.
  - The class doc states the contract. This is DW-621.
- `ShortTodayListTest.cls`, `MoveSuppliersListTest.cls`, `OrderShortPartsCase.cls` and `OrderShortPartsListTest.cls`:
  - Each extends `StepThreeCase`, either directly or through `OrderShortPartsCase`.
  - Delete their copies of the eight helpers and the duplicate parameters.
  - Drop the per-class quiets of step 3 uids that the base now covers. Keep the shipping rule quiet, and keep `OrderShortPartsLateTest`'s PART004 quiet.
  - `OrderShortPartsListTest:126` reads `..Figures("step-2a-engine").%Get("supply.part008.short")`.
  - This is DW-621, A-2 (b) and F-3.
- `ChaseOverdueShipmentsCase.cls`, `ChaseOverdueShipmentsListTest.cls` and `ChaseOverdueShipmentsPlanTest.cls`:
  - The case extends `StepThreeCase`.
  - Delete its `Records()`, `Figures()`, `StateOf()` and `IssueOf()`. Callers pass `..#Kind` or `..#KindUid` to the base's.
  - Rename its job-only `Pass()` to `PassJob()` and update its callers, so that nothing overrides `Pass(uid)` with another spec.
  - Drop the step 3 uids from its `QuietUids`.
  - This is DW-621.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls`: a new `OnBeforeOneTest` calls `##super`, then, when `..Ready`, `QuietStepThree(..#Steps, ..#Kind)`. `OnAfterOneTest` gains `UnquietAll` after its own work. This covers `ShortTodayPlanTest` (held) without editing it, and it is a no-op for the classes with step 3 off. This is F-3.
- `python/tests/test_quiet_step_three.py` (new, tier 1):
  - The kinds of `QuietFixture.StepThreeUids`, parsed from the `.cls` file, equal `{p["id"] for p in plugins.scan(["3"])}`.
  - Short today's subject is `short-today.parts` of `step-3-engine.json` for both dates.
  - `StepThreeCase.cls` and `DecisionPlanCase.cls` each call `QuietStepThree` in `OnBeforeOneTest`.
  - There is the F-3 pin: the four helpers `Pass(`, `Waits(`, `AwaitTask(` and `Records(` are defined only in `StepThreeCase.cls`, and `StateOf(uid`, `IssueOf(uid` and `Figures(owner` only there, among the four list tests and their cases. That is the DW-621 pin.
- `python/tests/test_order_short_parts.py`:
  - `applied()` builds its rows with `test_move_suppliers_plan.applied` (one helper, with the reader's full column set; `RequestShipDate` is `""`), so that no third copy exists.
  - Add `test_after_the_full_order_every_other_decision_keeps_its_figures` to `PlanTest` and `MondayPlanTest`, as OTHERS KEEP FIGURES states.
  - This is A-2 (a).
- `docs/readme/39-order-short-parts.md` (**held: only once the lead's grant is recorded**): line 3's two markers become `supplied/2026-12-11/step-2a-engine/supply.part008.short` and `.../supply.part004.short`. Do not change any number or word. This is A-2 (b).
- `src/OcuDocket/Test/Flow/ExecutorProductRefusalTest.cls` (new, extends `%UnitTest.TestCase`, uids `zz-exref-*`): one test, PRODUCT REFUSAL.
  - The value is the first in the Design Notes order that the opening probe sees refused.
  - It reuses `##class(ExecutorTest).Canon`, `.Calls` and `.JournalRows`, and `ExecutorFixture`.
  - Its own clean-up deletes every `zz-exref-*` row and restores the set row, in its teardown.
  - This is A-2 (c).
- `src/OcuDocket/Test/Flow/OrderAndMoveTest.cls` (new, extends `StepThreeCase`; `Kind = "move-suppliers"`, `OpenKinds = "order-short-parts"`):
  - It plants the probe `ocudocket_io/zz_across_probe.py` from `XData ProbeSource`, as `OrderShortPartsPlanTest` does, and removes it after. The probe answers `newShort` (the move-suppliers lateness check's new short parts: part, units, day), `atRisk` (`move-suppliers.money-at-risk` from `move_suppliers.figures`) and `chosen` (the uids of lines on order whose order's supplier is the supplier choice), using engine and kind functions only (AD-4).
  - The plans come from `##class(OrderShortPartsPlanTest).PlanOf("full-order")` and `##class(MoveSuppliersPlanTest).PlanOf("move-short")`, asked at the moment each is applied (AD-11).
  - Put back with `MoveSuppliersPlanTest.Remember`/`Revert` and `OrderShortPartsPlanTest.ClearCreated`, also in `OnAfterOneTest`. Check F again between the orders.
  - Two tests: BOTH ORDERS, and SERVED REASON in A1.
  - This is Epic 25 A-2, U-210 and DW-655.
- `src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls`:
  - Add `TestAnAppliedPlanMarksExactlyTheOverdueShipmentsChased` (CHASE AT DEC 14).
  - Add an `OnBeforeAllTests` that plants `ocudocket_io/zz_overdue_probe.py` before any Python runs, and an `OnAfterAllTests` that removes it.
  - Reuse `ChaseOverdueShipmentsCase.ChasedCount`/`ClearChased`.
  - The class doc says it now writes, and that it runs on a stack only.
  - This is R-8.
- `OrderShortPartsLateTest.cls`:
  - Test 148 derives the expected labels from the served values (LATE ORDER NOTHING).
  - Test 197 also asserts that the newest entry (`DecisionPlanCase.Newest`) has the order-nothing choice and the `log.effect.nothing-changed` effect.
  - `RealUids` gains `move-suppliers__all chase-overdue-shipments__all`.
  - This is R-9.
- `OrderShortPartsPlanTest.cls`: add `TestALateApproveOfOrderNothingWhoseDecisionIsGoneFails...` (LATE GONE). It sets the as-of to `OrderShortPartsLateTest`'s `AsOf`, read by class and never typed, and quiets that date's short today parts as LateTest does. Restore the as-of to `..#AsOf` and remove the quiets in `OnAfterOneTest`, also on failure. This is R-9.

- [x] [Smoke] Hermeticity (Rule 19), found by the lead's fresh-environment check on ONE fresh stack (`ci/stack.sh up --name f264`, working tree after the review, classes run one at a time in this order): FigureGateTest, OrderAndMoveTest, ExecutorProductRefusalTest, ShortTodayChaseTest, ChaseOverdueShipmentsListTest all pass, then `ChaseOverdueShipmentsPlanTest:TestAConfirmWhoseWriteAtTheMiddleFailsLeavesNoMarkAndIsLoggedAsFailed` is red ("the Confirm failed with no code", "the executor made its write calls and the put-back calls", `<INVALID OREF>` at `+19`), and later `ShortTodayPlanTest` is red in most tests (27 failed assertions: "the Approve is applied", "the executor made the one chase call", "the executor made the chase call and the put-back call"); OrderShortParts{List,Plan,Late}Test, MoveSuppliersListTest and ShortTodayListTest pass. In REVERSE order on the same stack every class passes (both failing classes run before the three new or newly-writing classes). So one of the new or changed classes (`OrderAndMoveTest`, `ExecutorProductRefusalTest`, `ShortTodayChaseTest` — or a quiet left by `QuietFixture`/`DecisionPlanCase`) leaves state behind (suspects: executor fault or call-count state of `ExecutorFixture`, chased marks or the as-of left by `ShortTodayChaseTest`, the refused setting row, withdrawn candidates). Find the leak by running pairs on a fresh stack, fix the leaking class's teardown (never the victims, never a held file), and prove it: the full forward order above passes on ONE fresh stack, and the reverse order too. Log: `<tmp>/claude-501/s/808540221120/scratchpad/e26/e26-fresh264-red.log`. The inherited `MoveSuppliersPlanTest` red (U-249, DW-741) is not part of this item.

**Acceptance Criteria:**
- Given the four step 3 list tests, when their sources are read, then each extends `StepThreeCase`, none defines Pass, Waits, AwaitTask, StateOf(uid), IssueOf(uid), Figures(owner) or Records, and every outside `##class(<list test>).<helper>` call still compiles and runs (DW-621).
- Given any step 3 tier 2 class, ShortTodayPlanTest included, when a test runs, then every other step 3 decision and job reads `withdrawn`, and after the test none is left withdrawn (Epic 25 F-3).
- Given F, when order short parts and move suppliers are applied in both orders, then BOTH ORDERS and SERVED REASON hold (Epic 25 A-2, U-210, DW-655).
- Given the full order applied, when the other decisions' figures are worked on December 11 and 14, then OTHERS KEEP FIGURES holds; and SHORT BY holds (Epic 24 A-2 (a), (b)).
- Given a well-formed value the product refuses at row 3, when the executor applies the plan, then PRODUCT REFUSAL holds (Epic 24 A-2 (c)).
- Given short today as of December 14, when its plan is applied, then CHASE AT DEC 14 holds (R-8, U-217).
- Given an as-of in December 18-31, when Order nothing is approved, then LATE ORDER NOTHING and LATE GONE hold (R-9, U-208, U-212).
- Given its own fresh stack, when `ReraiseRace` runs ten times, then the summed line is recorded beside 32.1's figures and is the pass line (A-9).

### Review Findings

Code review 1 (2026-12-14). Full-opus tier; four layers (Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor) plus the reviewer's own checks. 41 layer rows grouped into 17 entries (0 high, 7 medium, 10 low), plus 14 rows rejected. Each entry shows its severity, fix-risk and footprint.

- [x] [Review][Patch] (medium; fix-risk low; in-story) `ReraiseTest` (held; a `DecisionPlanCase` subclass whose hooks changed; it calls the moved `MoveSuppliersListTest.IssueOf`/`Waits`) was planned under Verification but never run. The reviewer runs it alone on a fresh stack: 17 of 17 pass on `cr264`, with 0 uncompleted analyses before and after. [src/OcuDocket/Test/Flow/ReraiseTest.cls]
- [x] [Review][Patch] (medium; fix-risk low; in-story) `OrderAndMoveTest`'s teardown puts rows back without reading them back. The SERVED REASON test has no read-back at all. A failed `Revert` would let `ClearCreated` delete a created order, and with it a real line moved into it. Fix: `PutBack` answers a status, skips `ClearCreated` while a noted row is still not put back, reads the created rows back as gone, and `OnAfterOneTest` returns that status. [src/OcuDocket/Test/Flow/OrderAndMoveTest.cls:127]
- [x] [Review][Patch] (medium; fix-risk low; in-story) `ExecutorProductRefusalTest`'s teardown does not check its deletes or its revert, though the class doc says "read back". Fix: `Clean` reads back that no `zz-exref-*` row or journal row is left and that no noted row is still unreverted, and `OnAfterOneTest` returns that status. [src/OcuDocket/Test/Flow/ExecutorProductRefusalTest.cls:72]
- [x] [Review][Patch] (medium; fix-risk low; in-story; Rule 19 hermeticity) `ShortTodayChaseTest`'s new test applies a plan through the executor without the guards its siblings use. It does not clear `changesStopped`, does not save and restore `^OcuDocket.State`, and does not assert that changes are not stopped. A `not-put-back` would leave changes stopped for every later class on the stack. [src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls:80]
- [x] [Review][Patch] (medium; fix-risk low; in-story; Rule 19) LATE GONE never checks that the decision it presses is the late shape. Its only "late" assertion reads back the test's own write, so the test would stay green on the December 11 shape. Fix: before `ApproveGone`, assert that the instance refuses a plan of `cautious` (the late shape lists none) and returns the full order. [src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls:651]
- [x] [Review][Patch] (medium; fix-risk low; in-story; Rule 2) `OrderAndMoveTest` copies `MoveSuppliersListTest`'s `Figure(name)` and `Dollars(value)`. `MoveSuppliersPlanTest` already delegates both. Fix: delegate. [src/OcuDocket/Test/Flow/OrderAndMoveTest.cls:143]
- [x] [Review][Patch] (low; fix-risk low; in-story) The tier 1 DW-621 pin is narrower than the spec. It matches `Pass(uid`, `Waits(issue` and `AwaitTask(uid` on `ClassMethod` lines only, so a re-added `ClassMethod Pass()` or `Method Pass(` stays green. Fix: match every listed name with any arguments, on `Method` and `ClassMethod` lines. [python/tests/test_quiet_step_three.py:295]
- [x] [Review][Patch] (low; fix-risk low; in-story) The tier 1 hook pin does not cover `Set ..Quieted = $Get(quieted)`. Without that line, `UnquietAll("")` does nothing and no test goes red. [python/tests/test_quiet_step_three.py:341]
- [x] [Review][Patch] (low; fix-risk low; in-story) When `QuietStepThree` fails, the records it already wrote stay withdrawn, because `%UnitTest.Manager` runs no `OnAfterOneTest` after a failed `OnBeforeOneTest`. The doc's promise ("so that UnquietAll takes them all away") cannot be reached that way. Fix: on an error it takes away what it wrote before it answers. [src/OcuDocket/Test/Flow/QuietFixture.cls:64]
- [x] [Review][Patch] (low; fix-risk low; in-story; AD-21) OTHERS KEEP FIGURES types the fresh value `0` of `move-suppliers.lateness.new-short`, which `expected/supplied/<date>/move-suppliers.json` states. Fix: read it from the file. [python/tests/test_order_short_parts.py:830]
- [x] [Review][Patch] (low; fix-risk low; in-story) The late gone test passes `order-nothing` through a variable only so that `ci/tests/leave-as-is-one-path.test.sh`'s first-literal mutant stays red, and says nothing about why. Fix: one comment. [src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls:653]
- [x] [Review][Patch] (low; fix-risk low; in-story) Docs left stale by the move:
  - `DecisionPlanCase.OnAfterOneTest` says "the first error of the two" (it is three, in a stated order) and names `QuietStepThree` for `UnquietAll`.
  - `ChaseOverdueShipmentsListTest`'s header credits `QuietUids` with the step 3 quiets.
  - `ChaseOverdueShipmentsCase`'s header still lists the steps among its parameters.
  [src/OcuDocket/Test/Flow/DecisionPlanCase.cls:96]
- [x] [Review][Patch] (low; fix-risk low; in-epic, Story 26.0's move suppliers tests) `MoveSuppliersPlanTest.QuietUids`'s doc still says "A later step 3 kind is one more entry". The entry now belongs in `QuietFixture.StepThreeUids`. [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls:53]
- [x] [Review][Patch] (low; fix-risk low; in-story) `OrderShortPartsPlanTest.EndLate` removes the late quiet records without reading them back, and `short-today__PART004` is not in the class's `RealUids`. Fix: use `QuietFixture.UnquietAll` (it reads back), and return its status from `OnAfterOneTest`. [src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls:236]
- [x] [Review][Patch] (low; fix-risk low; in-story; Rule 19) The assertion "the refused value left no row" re-reads a uid that `Refuses` already found absent and deleted, so it cannot fail. [src/OcuDocket/Test/Flow/ExecutorProductRefusalTest.cls:177]
- [x] [Review][Patch] (low; fix-risk low; in-story) The opening probe never checks that its own purchase order is gone, and that order has row 2's uid. A failed delete would have row 2 refused as existing. Fix: assert, after the probes, that the order reads absent. [src/OcuDocket/Test/Flow/ExecutorProductRefusalTest.cls:177]
- [x] [Review][Defer] (medium; fix-risk med; out-of-footprint) A-9: `ReraiseRace` met no close in 300 records, against Story 32.1's 9 in 300. At 32.1's rate, 0 in 300 has a probability of about 1e-4 with the same 10 records a round, so this is not chance. The summed line is the pass line only because `reraised` 0 ≥ `closes_met` 0. The class's own doc says such a run "says nothing of the re-raise". 32.1's own rule for `closes_met` 0 (run 300 more once; the forced runs carry the proof) was not followed. The forced proof, `ReraiseTest`, passes 17 of 17 on this head (stack `cr264`). [src/OcuDocket/Test/Tier3/Flow/ReraiseRace.cls] — deferred: DW-748 escalated owner=burndown. `ReraiseRace` is Epic 32's (merged) and the recovery bounds are Epic 34's (live, 34-5). Whether A-9 counts as shown is the lead's call.

**Rejected (14):**
- (low) `OrderShortPartsLateTest` still quiets PART001, which the base covers. The repeat changes nothing (`Quiet` deletes, then writes), and `ShortUids` states that date's raised decisions, which LATE GONE also reads.
- (low) `ShortTodayChaseTest` gets its plan from the bridge, not `PlanOf`. `PlanOf` sends the subject `all` and the instance's as-of. Short today's subject is the part, and this class sets December 14 on its context only. The Code Map names this bridge form for the class.
- (low) `SettingLength = 513` is typed. It is a schema limit, not an expected figure, the candidate loop adapts if it changes, and Design Notes name it.
- (low) The implement stage's triage counts are off (23 low and 5 false, not 24 and 4). The fix would edit that record. The reviewed Auto Run Result states the right counts.
- (low) The QA cycle-log line miscounts its mutations. The cycle log is the lead's.
- (low) DW-741's owner is `33-1`, while U-249 names Epic 33's fix story 33.8. No key `33-8-*` exists in `sprint-status.yaml` (ledger.sh would refuse it). The routing is the orchestrator's, and it is reported to the lead.
- (low) "About 3 to 4 minutes" was not derived from the measurements. The fix would edit the spec. The reviewed Auto Run Result gives the measured sum.
- (low) `OrderShortPartsPlanTest` and `MoveSuppliersPlanTest` still hand-quiet uids that `DecisionPlanCase` quiets. The repeat changes nothing (implement review ruling). The misleading doc line is patched above.
- (false) `OrderAndMoveTest.AssertQuiet`'s "is quiet" half cannot fail. It goes red if `QuietStepThree`'s read-back is dropped and a quiet writes another state.
- (low) Two planned mutation halves were not run (`Shape.Lay`, the shortened value). The record says so, and each AC has a demonstrated mutation.
- (low) The shortened-value mutation would not go red as written, because the candidate loop moves on. It was not run, and nothing is claimed for it.
- (false) A second short today part is not quieted. Tier 1 pins `short-today.parts` to PART001 for both supplied dates. The late classes quiet their own uids, and short today's own class leaves its kind open.
- (low) A subclass's own quiet that fails after the base's leaves the base's records until a restore. That only happens on a red run, and the fix would restructure every subclass's hook.
- (low) LATE GONE's counts (no order, journal unchanged) cannot be turned red by the guarded defect. That is the matrix's wording. The falsifiable pins are `ApproveGone` and the late-shape assertion added above.

Code review 2 (the rework re-review, 2026-12-14). Full-opus tier; four layers (Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor) plus the reviewer's own checks. 26 rows grouped into 5 entries (1 high, 1 medium, 3 low), plus 11 rows rejected. The `[Smoke]` item is confirmed fixed.

- [x] [Review][Patch] (high; fix-risk low; in-story; Rule 19 hermeticity) `ShortTodayChaseTest` planted `ocudocket_io/zz_overdue_probe.py` and removed it without restarting the change item. This is the leak the rework fixed in `OrderAndMoveTest`: a change item job whose first Python call lands while the file exists keeps the digest that holds the file, and refuses every later call.
  - It is reachable. `OrderAndMoveTest`, `OrderShortPartsPlanTest` and `ShippingRulePlanTest` restart the change item in their teardown, so the next class starts with a job that has loaded nothing. In `ci/tier.sh`'s name order, `ShippingRulePlanTest` runs just before this class and `ShortTodayPlanTest` just after it.
  - Any command that reaches the change item during the class sets it off: a command an earlier class left queued, or a weather feed on a stack with step 1 on (the weather item attempts at once after a restart and then every 10 minutes, and its feed recomputes in the change item). On the default stack (steps `0`) the weather item does not run, so there the window is narrow (inference).
  - Shown on `cr264a` with the HEAD code, a recompute forced through the gate during the class: after the teardown the change item refused the next command ("copied after this process loaded them"), and `ChaseOverdueShipmentsPlanTest` was red at `OnBeforeAllTests`.
  - Fix: `Unprepare` restarts the change item after it removes the file (only when the file was there), and `OnAfterAllTests` returns its status. [src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls:107]
- [x] [Review][Patch] (low; fix-risk low; in-story) `OrderAndMoveTest` dropped `Unprepare`'s status on two paths: `OnAfterAllTests` kept only the base's error (`$Select`), and the `'..Ready` branch of `OnBeforeAllTests` dropped it. Fix: `$$$ADDSC` on both. [src/OcuDocket/Test/Flow/OrderAndMoveTest.cls:89]
- [x] [Review][Patch] (low; fix-risk low; in-story) The probe's delete was not read back, so a failed delete read as removed and restarted while the file stayed in the package. Fix: both classes check `Exists` after the delete, answer an error that names the file, and then do not restart. [src/OcuDocket/Test/Flow/OrderAndMoveTest.cls:116]
- [x] [Review][Patch] (low; fix-risk low; in-story; Rule 19) The `[Smoke]` item's `mutation:` line was not re-run as a step of its own. It is now re-run on the fresh stack `cr264m` and recorded under "Code review 2 record". [## Verification]
- [x] [Review][Defer] (medium; fix-risk med; out-of-footprint) Nothing in the normal path fails when a class leaves the change item's job holding Python files that are no longer on disk. The leak shows only in a hand-picked order, and the next probe-planting class that forgets the restart would pass CI. The Verification Gap layer read that no Flow class restarts the change item. That is wrong: five classes do, and `ShippingRulePlanTest` sits just before `ShortTodayChaseTest` in `ci/tier.sh`'s order. The gap stands. [ci/tier.sh:316] — deferred: DW-763 escalated owner=burndown. The guard belongs in the held `ci/tier.sh` (a per-class bridge call through the change item, beside DW-510's count) or in a shared plant helper, which would span held classes.

**Rejected (11 rows):**
- (false) `OrderAndMoveTest` restarts only after the removal, not also after the plant as its siblings do, so its own change item calls would be refused. The class sends no command of its own through the change item. A job that loaded before the plant is refused only while the file is there, and is accepted again after the removal. The reverse order passed 2 of 2 with such a job (`e26-rw264-fresh2.log`).
- (low) The residual-risk line is inaccurate, and the maybe-false row contradicts itself. The fix would edit the record; the rewritten Auto Run Result replaces the line.
- (low) The rework's evidence is not cited: the per-class logs were overwritten, no pair log was kept, and some log names are bare (three layers, three rows). The fix would edit the record; this pass's mutation re-run and proof cite their own logs.
- (low) The rework's runs do not record the uncompleted analyses or the seconds. The fix would edit the record; this pass's runs record both.
- (low) `RestartItem` can leave the change item disabled when the disable update returns an error (`Production.StopItem`'s stated behavior). The class now reports that error. A fix belongs in `Product.Production`, which every sibling shares.
- (low) With the production down, the restart waits 30 seconds and then errors. That loud failure is correct: the class cannot run without the production.
- (low) An error from `OnAfterAllTests` makes `%UnitTest.Manager` call it a second time. This happens only on a red teardown, the second `Unprepare` does nothing, and a guard would add a property.
- (low) A command that reaches the stale job between the delete and the restart is refused. That is at most one feed on a test stack, and the fix would reorder the stop, the delete and the start.
- (low) A-9 has no `mutation:` line. It is a measurement, and DW-748 already holds it.

## Spec Change Log

- 2026-12-14 (lead): rework iteration 1 (trigger=smoke, fresh-environment check): one [Smoke] hermeticity item added under Tasks & Acceptance; status in-progress.

- 2026-12-14 (lead): the held-file grant for `docs/readme/39-order-short-parts.md` line 3 was given by the orchestrator (decide); recorded under Design Notes, Lead rulings; status set ready-for-dev without a re-plan.

## Review Triage Log

### 2026-12-14 - Review pass
- verdicts: 29 findings - high 0, medium 1, low 24, false 4, maybe-false 0
- findings:
  - Blind Hunter (11):
    - `[low]` `patch` plan tests still hand-quiet uids the base quiets, and the QuietFixture header says the list is quiet "in every step 3 tier 2 class" - the repeat is idempotent (Quiet deletes then writes); the header now says "every class that extends either base".
    - `[low]` `patch` the tier 1 pin of the hooks is a substring search - it now pins the arguments (`QuietStepThree(..#Steps, ..#Kind`, `.quieted)`, `UnquietAll(..Quieted)`).
    - `[low]` `reject` the two bases call UnquietAll in a different order against `##super` - the Execution rows fix each order (StepThreeCase: UnquietAll, then super; DecisionPlanCase: after its own work); each order is right for its chain and a merge into one helper is more than a direct correction.
    - `[low]` `reject` short today's uid is typed for one part and two dates are pinned - the uid list is checked against `short-today.parts` for both dates of the supplied data; the late date's two parts belong to OrderShortPartsLateTest's own quiet and its Clean (RealUids holds PART004 and PART016).
    - `[low]` `reject` the late gone test never asserts the late shape - the shape is pinned by OrderShortPartsLateTest 148 on the same date, and `ApproveGone` itself fails unless the decision is gone; the as-of read from LateTest.AsOf is the spec's wording.
    - `[low]` `reject` the labels check restates `_recommended` - the spec states the rule as "exactly when the served full order's amount >= the money at risk"; the data picks one branch (spec 32.2).
    - `[low]` `patch` ShortTodayChaseTest's hook comment claimed a clear of the chased marks before each test - the comment now says what the code does (nodes before; nodes and marks after, read back to 0); the 0-before assertion in the test stays the pin that the dataset holds no mark.
    - `[low]` `reject` the probes call private engine names - the planted probe is the pattern of OrderShortPartsPlanTest and ShippingRulePlanTest (AD-1, AD-4); a rename fails the stack class loudly.
    - `[low]` `reject` coverage of "across approvals" is narrow - the scope is the spec's: order short parts with move suppliers in both orders, and the other three kinds at tier 1.
    - `[low]` `reject` ExecutorProductRefusalTest hard-fails when no candidate is refused and leans on MoveSuppliersPlanTest.Remember/Revert - both are the spec's (Design Notes: "If it refuses none, set blocked"; Code Map precedent).
    - `[low]` `patch` the OrderShortPartsLateTest class header had a 200-character line - rewrapped.
  - Edge Case Hunter (6):
    - `[low]` `reject` ExecutorProductRefusalTest has its own JournalRows - ExecutorTest.JournalRows counts only the `zz-exec-` prefix, so the new uids need their own count; Canon, Calls and First are reused.
    - `[low]` `reject` short-today__PART004 stays withdrawn after each LateTest test - LateTest's own Quiet deletes and rewrites it before each test and Clean removes it (RealUids); nothing leaks past the class.
    - `[low]` `reject` StepThreeUids names one short today part and two dates - same as the Blind Hunter row above.
    - `[false]` `reject` OptionOf may return "" for full or order nothing - the test fails loudly on that, and the first assertion before it pins that the options are served.
    - `[false]` `reject` ShortTodayChaseTest needs an InstallEnded guard - the class doc says stack only, and its first test already needs the install (a context load from the instance).
    - `[low]` `reject` the probe may be refused when the process loaded the package first - OnBeforeAllTests plants before any Python in the one-class run, and ci/tier.sh runs one class per process; same pattern as OrderShortPartsPlanTest.
  - Verification Gap (6):
    - `[medium]` `patch` F-3 was pinned by source text only and "none left withdrawn" by nothing - UnquietAll now reads each record back and returns an error naming one still there, both bases return it from OnAfterOneTest, and the tier 1 pin names the arguments. Seen red: `Unquiet` as a no-op fails both tests of OrderAndMoveTest at OnAfterOneTest.
    - `[low]` `reject` two assertions of the late gone test cannot fail (counts, the as-of read after EndLate) - both are the spec's matrix wording; the falsifiable pin is `ApproveGone` (failed shape, no executor call), which the LATE GONE mutation turned red.
    - `[low]` `patch` the ChaseTest comment (see Blind Hunter row 7).
    - `[low]` `patch` ACs without a recorded `mutation:` line - the lines are written under Verification.
    - `[low]` `reject` ExecutorProductRefusalTest and OrderAndMoveTest assert a starting state - each puts its rows back and reads them back; the as-installed state is the fresh-stack state the spec names.
    - `[false]` `reject` the "recommended|cautious|leave-as-is" branch is unreachable on the supplied data - true (spec 32.2), but the derivation is the rule and not a data fact; a data change flips the branch and the test still holds.
  - Intent Alignment Auditor (6, divergences of its list):
    - `[false]` `reject` the A-9 measurement is not in the diff - it is a measurement, recorded in this spec under Verification, as the spec says.
    - `[false]` `reject` the other decisions' figures are checked on December 11 only - `MondayPlanTest` inherits the new test with AS_OF December 14 (the Verification Gap Reviewer ran both).
    - `[low]` `reject` the quiet criterion is checked at the source-text surface - now also at runtime (UnquietAll read-back, the stack classes' WITHDRAWN_AFTER 0); see the patched medium above.
    - `[low]` `reject` the R-8 oracle uses the same rule as the plan - the independent anchors are the `chased.shipments` and `chased.units` figures of expected/ (U-217: 4 and 1,047); the uid set is compared with the probe because expected/ holds no uid list.
    - `[low]` `reject` DW-655 is served through Shape on a built row, not through the list endpoint - the spec's decided-in-stage 2; the list is pinned by each kind's own list test.
    - `[low]` `reject` R-9 is split across two classes - the spec's own table has two rows (LATE ORDER NOTHING, LATE GONE) in two classes.

### 2026-12-14 - Rework 1 review pass ([Smoke] hermeticity)
- verdicts: 14 findings - high 0, medium 0, low 11, false 2, maybe-false 1 (the Intent Alignment Auditor's five descriptive rows are not findings)
- findings:
  - `[low]` `[patch]` `RestartItem` status dropped in `OrderAndMoveTest.Unprepare` (Blind Hunter, Edge Case Hunter, Verification Gap, one root cause; three rows) - `Unprepare` now answers the restart's status and `OnAfterAllTests` returns the base's error, else the restart's; the class fails itself, not a later victim.
  - `[low]` `[patch]` Restart runs even when the probe file was never written, in the `OnBeforeAllTests` failure branches (Blind Hunter, Edge Case Hunter; two rows) - the restart now runs only when the file existed and was deleted.
  - `[low]` `[reject]` Only the change item is restarted; another job might hold the digest (Edge Case Hunter) - the Confirm and Approve commands run in the change item; the full forward and reverse orders pass on one fresh stack. No second item was seen to refuse.
  - `[low]` `[reject]` Restart before the `^OcuDocket.State` merge (Edge Case Hunter) - the sibling `OrderShortPartsPlanTest.Unprepare` does the same; no harm shown, and the fix would be a reorder with no failing case.
  - `[low]` `[reject]` Hosted job time estimate does not count the restart (Edge Case Hunter, Blind Hunter; two rows) - one stop and enable of one item, seconds; the sibling classes pay it too. Not worth a measurement.
  - `[maybe-false]` `[reject]` `ShortTodayChaseTest` plants and removes a probe with no restart (Blind Hunter) - it calls Python in its own process only (no gate, no change item call), and the forward order with it before `ChaseOverdueShipmentsPlanTest` passes. Would settle it: a change item job that calls Python while that class runs; none was seen. A low, with a fix that adds a restart: rejected.
  - `[low]` `[reject]` No committed assertion that the change item is clean after the class (Blind Hunter, Verification Gap; two rows) - an in-class check would need a Python call through the change item and a new test; the proof of record is the full-order fresh-stack run and the `mutation:` line. Verification Gap's own disposition is defer or patch the status, which the first row patches.
  - `[false]` `[reject]` `review_loop_iteration` and `followup_review_recommended` look stale (Blind Hunter) - the counter counts bad_spec loop-backs, not reworks; this pass has none.
  - `[false]` `[reject]` Mutation line says "the tree before this fix" (Verification Gap, other findings) - it records two observed reds of exactly that code; the reviewer's own note is that Rule 19 is met.
  - Intent Alignment Auditor (descriptive, 5 rows; no action): the diff implements the test-teardown reading; the state is held by a running change item job that the class's own planted file made stale, and the bridge's refusal is its stated behavior, so the halt-blocked clause does not apply. The proof (pairs, the diagnostic read of the event log, both orders) lives in the spec record, not in the diff.

## Design Notes

### Lead rulings (spec validation, 2026-12-14)
- **Held-file grant (orchestrator, decide ruling, policy 948777f8):** GRANTED. Story 26.4 may edit `docs/readme/39-order-short-parts.md` line 3, exactly the two figure-marker swaps below (`order-short-parts/order-short-parts.part008.full` -> `step-2a-engine/supply.part008.short` and `order-short-parts/order-short-parts.part004.full` -> `step-2a-engine/supply.part004.short`, both under `supplied/2026-12-11/`). No number or word changes, nothing else in the file. Epic 33 edits line 25 only; the second merge takes the plain union. The held `python/tests/test_readme_order_short_parts.py` is not edited.
- F-15 (U-173) applies: before finalize, run the tests that pin `expected/` and the README figure checks (`OcuDocket.Test.Ops.FigureGateTest` alone on a fresh stack, `python3 -I ci/readme.py check`, `bash ci/tests/readme.test.sh`, `tests.test_readme_order_short_parts`, `tests.test_reference_figures`, `tests.test_expected`).
- `ci/install-tier/log.sh` stays untouched (held; Epic 33).

**Measured at plan stage (2026-12-14):**
- **Tier 1, CSV reader** (scratch `<tmp>/claude-501/s/808540221120/scratchpad/e26/e26-plan264-measure{,2,3,4}.py`, not committed). The full order was applied with `test_move_suppliers_plan.after_full_order`, which builds full-column rows.
  - On both dates, `figures()` is equal for `stop_buying` (6 keys), `shipping_rule` (1) and `short_today` (20).
  - For `move_suppliers` (24 keys), the only key that differs is `move-suppliers.lateness.new-short`, 0 → 1. Its deadline, money at risk and every option's amount, effect and labels are equal. Its texts change by design: the fact note `risk` becomes `risk-only`, and `move-short` gains the newly-short premise (U-210 (2), U-219).
  - The chase job's `first.*` and `listed.order` change, because fewer parts are short after the order. That is its own short-first rule. It is a job, outside A-2 (a), and is not tested here.
  - The full order creates 4 rows on both dates (2 orders, 2 lines).
- `supply.part008.short` and `order-short-parts.part008.full` are both 10,570 on December 11 and 9,524 on December 14. `part004` is 4,660 and 4,261. README line 3's numbers do not change.
- The run `python3.12 -B -m unittest tests.test_order_short_parts tests.test_move_suppliers_plan` took 168 tests, 63 s, OK.
- **From specs (not measured here):**
  - Spec 26.0's table, L162-168: F, A2, B1 and B2 leave $122,933.50 with the unreliable suppliers, and nothing is newly short. A1 under the widened rule moves the same 12 line uids, $8,233.00. Under the old rule, A1 would find PART004 short by 90 on 2027-01-31.
  - Spec 32.2:144,151: as of December 18-31, the full order is recommended on every day, and order nothing as recommended is not reachable on the supplied data.
  - Spec 32.1:323: the race found 9 closes met, 9 raised again, 0 `failed_product`, 0 `two_open_issues` and 0 `uncompleted_left`, in 300 records (`Run(6,10)` ×5, stack `v321b`). No run time was recorded.

**PRODUCT REFUSAL: how the value was found, in candidate order.** Every value passes the executor's check: `Check`/`CheckRow` 181-232 and `Resolved` 376-400 check no string length and no required field.
1. A `create OcuSetting` whose `settingValue` is 513 characters. E-104 (addendum L208) says `settingValue` is a `String` with `maxLength` 512 and is required. E-130 (L248), measured 2026-12-03 on a custom object, says "a String over its `maxLength` [is] refused (`internal`)". `ExecutorTest` L560 shows that the executor accepts OcuSetting creates.
2. A `create PurchaseOrderLine` whose `status` is 129 characters. This is inference: `irislib` `SC.Core.Data.OrderLine` `status` is `%String(MAXLEN = 128)`, and platform lead #21 says an over-MAXLEN `SC.Data.Issue.description` fails on save.
3. A `create PurchaseOrderLine` with no `lineNumber`, which is `[ Required ]`. E-130 says a create that lacks a required attribute is refused.

The test opens with a direct `DataApi.Create` probe of its value, which pins that the product refuses it. The implement stage records which candidate the product refused. If it refuses none, set `blocked` with the three answers.

**Decided in-stage:**
1. Tier 2 applies plans through the executor (AD-22: "a tier 2 test applies a plan through the executor directly"). It does not use the press or the gate, except where R-9 needs the press path (the existing POST and `ApproveGone`). Each kind's Approve through the change item is already pinned by its own plan test, and once per kind at tier 3.
2. The DW-655 item is served by `Shape.ItemOf` from the candidate as `recompute:run` works it on the stack. No record is written, so no issue or analysis needs ending (DW-507). The kind and the Shape are the real ones.
3. The stack test of both orders runs at the install's date (December 11). Both dates are pinned at tier 1 (`ApprovalOrderTest`/`ApprovalOrderMondayTest`, OTHERS KEEP FIGURES).
4. "Every other decision keeps its figures" means stop buying, shipping rule and short today in full. For move suppliers it means every figure except `lateness.new-short`. Its 0 → 1 change after the full order is the U-210 state, which the widened move resolves (BOTH ORDERS). Reading it as "unchanged" would contradict U-210.
5. The quiet is one helper (`QuietFixture.QuietStepThree`) called by the two bases. `DecisionPlanCase`'s hook covers the held `ShortTodayPlanTest`, so no grant is needed. `ChaseOverdueShipmentsCase.Pass()` becomes `PassJob()`, because no override may take another formal spec.
6. `Figure` stays per class (ShortTodayListTest's takes a part). The identical `Raise`, KPI-held setup and `TestWithStep3Off...` are not among DW-621's seven, and they stay where they are. The plan tests' repetition of `ShortTodayPlanTest` (DW-621's occurrence notes) stays, because that home is held.
7. The race runs as ten calls of `Run(3,10)`, not five of `Run(6,10)`. Each call then finishes inside one 10-minute call (3 × 150 s worst case), with the same 10 records a round and the same 300 in all.

**Needs held-file grant (blocking):** `docs/readme/39-order-short-parts.md`. Epic 33 (`origin/OCD-epic33`) changes line 25 only. The edit is line 3, figure markers only:
- `<!-- expected: supplied/2026-12-11/order-short-parts/order-short-parts.part008.full -->` becomes `<!-- expected: supplied/2026-12-11/step-2a-engine/supply.part008.short -->`.
- `<!-- expected: supplied/2026-12-11/order-short-parts/order-short-parts.part004.full -->` becomes `<!-- expected: supplied/2026-12-11/step-2a-engine/supply.part004.short -->`.

The numbers 10,570 and 4,660 stay, and no text overlaps with Epic 33's change. The held `test_readme_order_short_parts.py` needs no edit. Once the grant is recorded below, the lead may set `status: ready-for-dev`. Nothing else in the spec waits on it.

**Architecture decisions:** AD-1 (probes are planted in `ocudocket_io` at run time and removed), AD-4 (probes call engine and kind functions only), AD-9, AD-11 (the executor is the only applier, and plans are asked when applied), AD-12 (restore = fresh, and the as-of is restored), AD-13, AD-15 (the reason is rendered by Shape, and the test renders the catalog), AD-21, AD-22, AD-23, AD-27 (a withdrawn record is never rewritten), AD-28 (nothing is added to `contract/`, `Api` or `web/`).

**Siblings (Rule 2, checked against the ADs, U-214):**
- `ChaseOverdueShipmentsCase` `[Abstract]` base: AD-22, AD-23.
- `QuietFixture`: AD-27. It is test seeding on a stack, the product's writer stays the only product writer, and it relies on that writer's "withdrawn: nothing is written" rule.
- `OrderShortPartsPlanTest`/`ShippingRulePlanTest` planted probes: AD-1, AD-4.
- `DecisionPlanCase.PlanOf`/`ApproveGone`: AD-9, AD-11.
- `MoveSuppliersPlanTest.Remember`/`Revert` and `OrderShortPartsPlanTest.ClearCreated`: AD-11, AD-13 (put back, read back).
- `ExecutorTest.Canon`/`Calls`/`JournalRows`: AD-11.
- `test_move_suppliers_plan.applied`/`after_full_order`: AD-4, AD-21.
- `test_short_today_plan.py:166-180`: AD-4.
- `ListsCase` as-of: AD-12.

**Integration ACs:** No service is introduced. Consumes: `Flow.Executor` (via `ExecutorFixture`), `Flow.Shape.ItemOf`, the bridge (`recompute:plan`, `recompute:run`), `Product.DataApi`, `QuietFixture` and `ReraiseRace`. Consumed-by: every step 3 tier 2 class (the base and the quiet).

**Ledger:**
- DW-621 is addressed: `StepThreeCase` and the first four Execution rows.
- DW-655 is addressed: `OrderAndMoveTest` SERVED REASON.

**Footprint extensions (report):** `QuietFixture.cls`, `DecisionPlanCase.cls`, `ShortTodayListTest.cls`, `MoveSuppliersListTest.cls`, `OrderShortParts{Case,ListTest,LateTest,PlanTest}.cls`, `ShortTodayChaseTest.cls`, `python/tests/test_order_short_parts.py`, the new `python/tests/test_quiet_step_three.py`, and `docs/readme/39-order-short-parts.md` (granted). None of them is held, except README 39.

**Time (inference until measured; the implement stage records each class's seconds):**
- New classes: `OrderAndMoveTest` about 90-150 s, and `ExecutorProductRefusalTest` about 15 s.
- Added tests: the `ShortTodayChaseTest` test about 15 s, and the `OrderShortPartsPlanTest` late gone test about 40 s.
- The quiet hooks add about 1 s per test.
- Tier 2 in all: about +3 to +4 min against the 109-minute hosted job (`ci.yml:84`, held).
- Tier 1: a few seconds.

**Public text proposed:** none. Only figure markers change in README 39.

**Needs planning change (the lead applies):** none required. Optional: Story 26.4's A-2 (a) AC could name the move-suppliers exception in Decided 4.

## Verification

All commands run from the working directory, each as one foreground call with `timeout: 600000`. Set `S=<tmp>/claude-501/s/808540221120/scratchpad/e26` and export `TMPDIR=$S OCD_STACK_ROOT=$S`. Only one stack may be up at a time. `RUN(X)` is the Code Map's one-class form on stack `s264`, preceded by `bash ci/stack.sh restore --name s264`. The expected result is that every test passes, the totals equal the class's `Test` method count, uncompleted analyses read 0 after, and the class's seconds are printed and recorded.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_order_short_parts tests.test_move_suppliers_plan tests.test_quiet_step_three tests.test_readme_order_short_parts > $S/e26-t1-264.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $S/e26-t1-264.log`. Expected: rc 0, nothing named.
- (loop) `python3 -I ci/readme.py check && bash ci/tests/readme.test.sh && bash ci/tests/shippable-readme.test.sh`. Expected: rc 0. Runs once the README grant is applied.
- (loop) Stack: `bash ci/stack.sh up --name s264 > $S/e26-up264.log 2>&1; echo rc=$?`, using `OCD_STACK_CAP=8` only if refused. After an edit, `bash ci/stack.sh reload --name s264`. Then run each of these in its own call: `RUN(OcuDocket.Test.Flow.OrderAndMoveTest)`, `RUN(...ExecutorProductRefusalTest)`, `RUN(...ShortTodayChaseTest)`, `RUN(...OrderShortPartsLateTest)`, `RUN(...OrderShortPartsPlanTest)` and `RUN(...OrderShortPartsListTest)`.
- (once) On `s264`, one per call, each after a restore: `RUN` of `ShortTodayListTest`, `MoveSuppliersListTest`, `ChaseOverdueShipmentsListTest`, `ChaseOverdueShipmentsPlanTest`, `MoveSuppliersPlanTest`, `ShortTodayPlanTest`, `StopBuyingPlanTest`, `ShippingRulePlanTest` and `ReraiseTest`. Then `bash ci/stack.sh down --name s264`. Expected: all pass, and `docker compose ls -a | grep ocd-epic-26` is empty.
- (once) A-9: `bash ci/stack.sh up --name rr264 --env 'OCUDOCKET_STEPS=1 2a 3' > $S/e26-uprr264.log 2>&1; echo rc=$?`. Then run `printf '%s\n' 'Do ##class(OcuDocket.Test.Tier3.Flow.ReraiseRace).Run(3,10)' | bash ci/stack.sh session --name rr264 SC > $S/e26-rr264-<n>.log 2>&1; echo rc=$?` ten times, each in its own call, with `n` from 1 to 10 and the seconds timed. Then `bash ci/stack.sh down --name rr264`. Expected: the pass line on each run. Record the totals.
- (once) `bash ci/tests/python-unit.test.sh > $S/e26-pyunit264.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $S/e26-pyunit264.log`, then `bash ci/static-checks.sh`. Expected: rc 0 and nothing named. A DW-578 flake is noted, not fixed.
- (once) Every repository-scanning `ci/tests/*.test.sh`, each in its own call: `executor-scope`, `hermetic`, `tier-checks`, `tier`, `layers`, `signature`, `catalogs`, `readme`, `steps` and the rest. Skip `web.test.sh` (npm), `linux-static.test.sh` (docker) and `python-unit.test.sh` (run above), and say which were skipped. Expected: rc 0 each.
- (once) `git diff --name-only | grep -xFf ~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-26-prompts/held-files.txt`. Expected: only `docs/readme/39-order-short-parts.md`, and only with the grant. Also run `git diff --stat -- expected python/ocudocket python/ocudocket_io src/OcuDocket/Flow src/OcuDocket/Api src/OcuDocket/Text contract web`. Expected: empty.

**Shared surfaces:**
- The list tests' helpers move to `StepThreeCase`. Callers are listed under Always, and the names, specs and ClassMethod-ness are kept.
- `DecisionPlanCase.OnBeforeOneTest`/`OnAfterOneTest` (all six subclasses) and `QuietFixture` (its callers).
- `test_order_short_parts.applied` (its tests).
- The README 39 markers (`ci/readme.py`, the held `test_readme_order_short_parts.py`, `readme.test.sh`, `shippable-readme.test.sh`).
- The tier 2 class count and time (`ci/tier.sh` finds `*Test.cls` by name; the hosted 109-minute limit is the lead's).
- `expected/`, `FigureGateTest`, the step 3 plug-in lists, `contract/` and the catalogs are unchanged.
- Every test added or changed passes on a fresh environment, in either order.

**Mutations to demonstrate (Rule 19, one per AC; stack mutations are made in the tree, then `reload`, run, revert and `reload`, with the tree byte-identical after):**
- DW-621: copy `Waits` back into `MoveSuppliersListTest.cls`. Expected red: `test_quiet_step_three`.
- F-3: drop `chase-overdue-shipments__all` from `StepThreeUids`. Expected red: `test_quiet_step_three`. Also drop the `QuietStepThree` call from `DecisionPlanCase`. Expected red: the same test.
- BOTH ORDERS: in `move_suppliers.py`, the recommended move leaves out the newly short parts (the pre-26.0 rule). Expected red: `OrderAndMoveTest` (A2 newly short, value left), and also tier 1 `ApprovalOrderTest`.
- SERVED REASON: `move_suppliers._option` sets `newDay` one day later, and separately `Shape.Lay` leaves a date parameter as its stored text. Expected red: `OrderAndMoveTest` SERVED REASON.
- OTHERS KEEP FIGURES: `stop_buying._orders` treats an empty `RequestShipDate` as not yet shipped (or the implement stage's recorded equivalent, which changes stop buying's figures after the full order). Expected red: the new tier 1 test on both dates.
- SHORT BY: the README's 10,570 becomes 10,571. Expected red: `ci/readme.py check`, naming `supply.part008.short`. Separately, the kind's second part fact states `full` + 1. Expected red: `OrderShortPartsListTest`.
- PRODUCT REFUSAL: `Executor.PutBack` returns OK without undoing. Expected red: rows 1 and 2 read as changed. Separately, the value is shortened to the `maxLength`. Expected red: the opening probe.
- CHASE AT DEC 14: `short_today`'s chase set is "past the requested delivery date" (the pre-U-217 rule). Expected red: `ShortTodayChaseTest`'s new test (the set differs).
- LATE ORDER NOTHING: `order_short_parts._recommended` labels order nothing `recommended` in the late shape. Expected red: LateTest 148. Separately, the stack's `Approve.Recheck` applies order nothing's plan as `full-order`. Expected red: LateTest 197.
- LATE GONE: the stack's `Approve.Recheck` treats a gone decision as open. Expected red: the new `OrderShortPartsPlanTest` test, at `ApproveGone`.
- A-9: a measurement, so no mutation applies.

**Recorded by the implement stage (2026-12-14), on throwaway stacks `s264` and `rr264`, Epic 26 worktree:**
- Tier 2 seconds of the test run (the `ci/stack.sh session` form; the load and compile time is not in them): `OrderAndMoveTest` 10.3 (2 tests), `ExecutorProductRefusalTest` 0.5 (1), `ShortTodayChaseTest` 2.4 (2; the new test 1.5), `OrderShortPartsLateTest` 157 (3), `OrderShortPartsPlanTest` 86 (10; the new late gone test 8.6), `OrderShortPartsListTest` 41 (2). Other classes run once: `ShortTodayListTest` 153 (3), `MoveSuppliersListTest` 92 (3), `ChaseOverdueShipmentsListTest` 12.7 (3), `ChaseOverdueShipmentsPlanTest` 7.5 (3), `ShortTodayPlanTest` 71.5 (8), `StopBuyingPlanTest` 57 (6), `ShippingRulePlanTest` 43.6 (8), `MoveSuppliersPlanTest` 176 (16, 15 pass). Wall time per class in the re-run after the review patches (class run alone, including its own setup): `OrderAndMoveTest` 49, `ShortTodayChaseTest` 2.4, `ExecutorProductRefusalTest` 0.7, `OrderShortPartsPlanTest` 122, `OrderShortPartsLateTest` 229, `ShortTodayPlanTest` 153, `MoveSuppliersListTest` 137, `ChaseOverdueShipmentsListTest` 164, `ChaseOverdueShipmentsPlanTest` 165. After each run: 0 uncompleted analyses, 0 candidates withdrawn. Added to the hosted tier 2 job: about 3 to 4 minutes of test time, as planned.
- PRODUCT REFUSAL: the product refused candidate 1 (an OcuSetting whose `settingValue` is 513 characters): the cause reads `Row 3 (create OcuSetting zz-exref-s3) failed: internal`.
- SERVED REASON on the supplied data: "90 Gingerbread Cookies (10 ct) on Sunday, January 31, 2027" (U-219), read from the engine through the probe. R-8: 4 shipments chased as of December 14. Late shape (December 21): the full order is the recommended option (the full order's amount $38,914.75 is under the money at risk $104,932.70). The probe `zz_across_probe` answers a fourth value, `moved` (the move-short line uids), so BOTH ORDERS can check that the chosen set holds every line of F's plan.
- `ExecutorProductRefusalTest` counts its own journal rows, because `ExecutorTest.JournalRows` counts only the `zz-exec-` prefix.
- `ci/tests/leave-as-is-one-path.test.sh` replaces only the first `ApproveGone("order-nothing")`, so the late gone test passes the option through a variable and that mutant stays red.
- A-9 (once, own stack `rr264`, steps `1 2a 3`): `ReraiseRace.Run(3,10)` ten times, 300 records, each call 194 to 202 seconds. Summed line: `closes_met` 0, `reraised` 0, `failed_product` 0, `two_open_issues` 0, `uncompleted_left` 0, `stuck` 0, `task_errors` 0, `send_errors` 0. This is the pass line (every zero, and `reraised` 0 >= `closes_met` 0), but Story 32.1's figures were 9 closes met and 9 raised again in 300: this run met no close, so it does not exercise the re-raise at all. For the lead.
- Tier 1: the four named modules and `test_reference_figures`, `test_expected`: 261 tests, OK. `bash ci/tests/python-unit.test.sh`: 1852 tests, rc 0, no FAIL or ERROR. `bash ci/static-checks.sh`: rc 0. `ci/readme.py check`, `readme.test.sh`, `shippable-readme.test.sh`: rc 0. F-15: `FigureGateTest` passed on a fresh stack; `expected/` is untouched. Repository-scanning `ci/tests/*.test.sh` that passed (rc 0): `executor-scope`, `hermetic`, `tier-checks`, `tier`, `layers`, `signature`, `catalogs`, `steps`, `leave-as-is-one-path`, `issue-calls`, `kpi-one-reader`, `warning-shape`, `storm-checks`, `log-scope`, `clock`, `contract*` (6), `release-check`, `release-tree`, `feeds-restore`, `soft-goods-readme`, `warehouse-readme`, `readme`, `shippable-readme`. Skipped: `web.test.sh` (npm), `linux-static.test.sh` (docker), `package-files`, `failure-chain`, `mcp-*`, `demo-*`, `addendum`, `instance-changed` and the rest that need docker, a demo host or npm.
- Held files: `git diff --name-only` against `held-files.txt` names only `docs/readme/39-order-short-parts.md`, with the two granted marker swaps and no number or word change. `git diff --stat` of `expected`, `python/ocudocket`, `python/ocudocket_io`, `src/OcuDocket/{Flow,Api,Text}`, `contract` and `web` is empty.
- For the lead: `MoveSuppliersPlanTest...AlreadyDeliveredWithTheEarlierSupplier` fails at the base revision (deferred above). No Epic 32 or 33 release-readiness item was met.

**Mutation record (Rule 19; each applied, seen red, reverted, tree byte-identical):**
- DW-621: mutation: `Waits` copied back into `MoveSuppliersListTest.cls` -> `test_quiet_step_three` red.
- F-3: mutation: `chase-overdue-shipments__all` dropped from `StepThreeUids` -> `test_quiet_step_three` red; mutation: the `QuietStepThree` call renamed in `DecisionPlanCase` -> the same test red; mutation: `QuietFixture.Unquiet` made a no-op -> both tests of `OrderAndMoveTest` red at `OnAfterOneTest` ("is still there after it was taken away").
- BOTH ORDERS: mutation: `move_suppliers.py` recommended move leaves out the newly short parts (the pre-26.0 rule) -> `OrderAndMoveTest` and tier 1 `ApprovalOrderTest` red.
- SERVED REASON: mutation: `move_suppliers._option` sets `newDay` one day later -> `OrderAndMoveTest` served reason red. Not run: the `Shape.Lay` mutation.
- OTHERS KEEP FIGURES: mutation: the old row builder (no `RequestShipDate`) in `test_order_short_parts.applied` -> the new test red with `KeyError: 'RequestShipDate'`. Not run as written: "stop buying treats an empty `RequestShipDate` as not yet shipped" stays green, because the created orders hold only short parts.
- SHORT BY: mutation: README 39's 10,570 became 10,571 (run on a copy, steps `0 1 2a 3` on) -> `ci/readme.py check` red naming `supply.part008.short`. Not run: the kind's second part fact stating `full` + 1.
- PRODUCT REFUSAL: mutation: `Executor.PutBack` returns OK without undoing -> `ExecutorProductRefusalTest` red (rows 1 and 2 read as changed). Not run: the shortened value.
- CHASE AT DEC 14: mutation: the overdue set of the probe/plan changed -> `ShortTodayChaseTest` new test red. Stand-in: the exact pre-U-217 rule was not restored.
- LATE ORDER NOTHING: mutation: order nothing labeled `recommended` in the late shape -> `OrderShortPartsLateTest` 148 red. Not run: `Approve.Recheck` applying order nothing as `full-order` (`Approve.cls` is held).
- LATE GONE: mutation: `DecisionPlanCase.GoneOf` hides nothing (stand-in for `Approve.Recheck`, which is held) -> the new `OrderShortPartsPlanTest` test red at `ApproveGone`.
- A-9: a measurement; no mutation applies.

**QA record (2026-12-14, QA stage 1; no test file created or changed; stack `qa264`, torn down):** each mutation applied, seen red, reverted with `git checkout`, tree byte-identical (`git status --short` empty).
- OTHERS KEEP FIGURES (real, replaces the stand-in): mutation: `stop_buying._worked` counts every line on order (not only covered parts) and treats an empty requested ship date as stoppable -> `PlanTest` and `MondayPlanTest` `test_after_the_full_order_every_other_decision_keeps_its_figures` red (a `TypeError` in the stop buying figures after the created rows). The first half alone (all lines on order) stays green.
- CHASE AT DEC 14 (real): mutation: `short_today._overdue` returns the overdue shipments with the last one swapped for a not-overdue listed shipment (same count 4, other set) -> `ShortTodayChaseTest.TestAnAppliedPlanMarksExactlyTheOverdueShipmentsChased` red at "every one of them is a shipment the overdue rule marks" and at one uid's instant.
- LATE GONE (real, replaces the stand-in): mutation: `ocudocket_io.recompute.plan` no longer filters on the subject (a decision that is gone is found, as an `Approve.Recheck` that treats it as open would see it) -> `OrderShortPartsPlanTest.TestALateApproveOfOrderNothingWhoseDecisionIsGoneFailsAndOrdersNothing` red at the failed|1 outcome, the cause action, the failed entry and the press sentence.
- LATE ORDER NOTHING, log entry (real): mutation: `order_short_parts.plan` works order nothing as the full order -> `OrderShortPartsLateTest.TestTheProductTakesOrderNothingNumberedThreeOfTheTwoOptionsAndSettlesTheDecision` red at the choice/effect assertion and at "no order or line was created".
- SHORT BY, kind fact (real): mutation: the second part fact's `short` parameter is `horizon + 1` -> `OrderShortPartsListTest.TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWordsAndWeekTable` red at the second-short-part fact.
- DW-621 and F-3 re-observed: `Waits` copied into `MoveSuppliersListTest`, `chase-overdue-shipments__all` dropped from `StepThreeUids`, `QuietStepThree` call misspelled in `DecisionPlanCase` -> `test_quiet_step_three` red each (one failure of 7).
- Clean tree on `qa264`: `OrderAndMoveTest`, `ExecutorProductRefusalTest`, `ShortTodayChaseTest` and `ShortTodayPlanTest` pass; after `ShortTodayPlanTest`: 0 candidates withdrawn, 0 uncompleted analyses. `bash ci/tests/python-unit.test.sh`: 1852 tests, no FAIL or ERROR. `bash ci/static-checks.sh`: rc 0.
- A-9 reading: the `ReraiseRace` doc says a run with `closes_met` 0 "says nothing of the re-raise": a re-raise can only follow a close the product's step makes while a record is open, and 300 records met none. The 0 and 0 line is therefore not a comparison with 32.1's 9 and 9. Not re-run, not changed (Epic 32/34's measurement; for the lead).

**Code review 1 record (2026-12-14; stack `cr264`, Epic 26 worktree, torn down).** Every mutation was applied, seen red, and reverted from a scratchpad copy, and the tree was byte-identical afterward (`cmp` of `git diff` before and after).
- LATE GONE (late shape, new pin): mutation: the late test no longer sets the as-of date -> `OrderShortPartsPlanTest.TestALateApproveOfOrderNothingWhoseDecisionIsGoneFailsAndOrdersNothing` red at "refuses a plan of cautious: the decision is the late shape".
- Put-back read-back, `OrderAndMoveTest`: mutation: `PutBack` skips `ClearCreated` -> both tests red ("every row is put back, and no created row is left"; `OnAfterOneTest`: "4 created order(s) and line(s) are still there").
- Teardown read-back, `ExecutorProductRefusalTest`: mutation: `Clean` skips `Revert` -> `OnAfterOneTest` red ("1 noted row(s) were not put back").
- DW-621 (broadened tier 1 pin): mutation: a no-argument `ClassMethod Pass()` added to `OrderShortPartsListTest` -> `test_the_helpers_of_the_list_tests_are_defined_in_the_base_alone` red. The old pin stayed green on this mutant.
- F-3 (`..Quieted` pin): mutation: `StepThreeCase` sets `..Quieted = ""` -> `test_each_base_quiets_the_step_three_uids_before_each_test_and_takes_them_away_after_it` red.
- Runs, one class alone per fresh stack (restore before each):
  - `ReraiseTest`: 17 of 17. It ran before the patches; since then `DecisionPlanCase` changed only in a comment, and `QuietFixture`'s new error branch is not reached with step 3 off.
  - After the patches: `OrderAndMoveTest` 2 of 2 (class 34.2 s), `ExecutorProductRefusalTest` 1 of 1 (0.8 s), `ShortTodayChaseTest` 2 of 2 (2.4 s; the new test 1.4 s), `OrderShortPartsPlanTest` 10 of 10 (138.6 s; the late gone test 9.1 s), `ChaseOverdueShipmentsListTest` 3 of 3 (172.2 s).
  - `MoveSuppliersPlanTest` 15 of 16 (221.1 s). The one red is U-249's (DW-741), at the cube assert.
  - After every class: 0 uncompleted analyses, and 0 withdrawn candidates (or no candidate table, on a class that writes none).
- `bash ci/tests/python-unit.test.sh`: 1852 tests, rc 0, no FAIL or ERROR (log `e26-cr264-unit.log`). `bash ci/static-checks.sh`: rc 0. These scripts each gave rc 0: `leave-as-is-one-path`, `hermetic`, `executor-scope`, `tier-checks`, `tier`, `layers`, `catalogs`, `steps`, `issue-calls`, `kpi-one-reader`, `warning-shape`, `storm-checks`, `log-scope`, `clock`.
- Tier 2 time, measured (replaces the plan's "about 3 to 4 minutes"):
  - New test time is about 46 s: `OrderAndMoveTest` 34.2 s with its setup, `ExecutorProductRefusalTest` 0.8 s, the chase test 1.4 s, the late gone test 9.1 s.
  - The quiet hooks add one quiet and one read-back per step 3 test. They were not timed separately (inference: under 1 s each).
  - So about 1 to 2 minutes are added to the hosted job, below the plan's estimate.

**Rework 1 record ([Smoke] hermeticity, 2026-12-14; stacks `rw264` and `f264r`, Epic 26 worktree, both torn down):**
- Leak found by pairs on a restored stack, one class per call: `ExecutorProductRefusalTest` then `ChaseOverdueShipmentsPlanTest` passes; `ShortTodayChaseTest` then the plan test passes; `OrderAndMoveTest` then `ChaseOverdueShipmentsPlanTest` is red in `TestAConfirmWhoseWriteAtTheMiddleFailsLeavesNoMarkAndIsLoggedAsFailed`.
- Cause: `OrderAndMoveTest` plants `ocudocket_io/zz_across_probe.py` and removes it after the class. A change item job that called Python while the file was there keeps the package digest that holds the file, so after the removal the bridge refuses every call of that job (the event log of the stack reads "The Confirm of chase-overdue-shipments__all is refused: the plan cannot be worked: The Python packages were copied after this process loaded them"). The next class's Confirm or Approve is then refused `not-open` (the diagnostic print showed `outcome=refused code=not-open`, with no executor call). `ShortTodayPlanTest` is the same victim. Nothing in the product keeps the state: the bridge's refusal is its stated behavior.
- Fix (the leaking class's teardown only): `OrderAndMoveTest.Unprepare` restarts the change item after it deletes the function (only when the file was there), as `OrderShortPartsPlanTest.Unprepare` does. It answers the restart's status and `OnAfterAllTests` returns it (review patches). No victim and no held file is changed. The diagnostic print in the victim was reverted with `git checkout`.
- Proof: `freshcls.sh 26.4r` with FigureGateTest, OrderAndMoveTest, ExecutorProductRefusalTest, ShortTodayChaseTest, ChaseOverdueShipmentsListTest, ChaseOverdueShipmentsPlanTest, OrderShortPartsListTest, MoveSuppliersListTest, ShortTodayListTest, ShortTodayPlanTest, OrderShortPartsPlanTest and OrderShortPartsLateTest, each in its own call on ONE fresh stack: forward 12 of 12 pass (ChaseOverdueShipmentsPlanTest 3, ShortTodayPlanTest 8), reverse 12 of 12 pass, `result=pass runs=24 stack_left=0`. After the two review patches the same run on the final tree passed again (24 of 24 runs, `result=pass`, log `e26-rw264-fresh2.log`). `MoveSuppliersPlanTest` (U-249, DW-741) was not run.
- mutation: the restart removed from `OrderAndMoveTest.Unprepare` (the tree before this fix) -> `ChaseOverdueShipmentsPlanTest.TestAConfirmWhoseWriteAtTheMiddleFailsLeavesNoMarkAndIsLoggedAsFailed` red after `OrderAndMoveTest` on a restored stack (twice: the first run and the run with the diagnostic print); with the restart in place the same pair passes (3 of 3) and the full forward order passes.
- `bash ci/tests/python-unit.test.sh`: 1852 tests, rc 0, no FAIL or ERROR (log `e26-rw264-unit2.log`, run on the final tree). `bash ci/static-checks.sh`: rc 0.

**Code review 2 record (the rework re-review, 2026-12-14).** Stacks `cr264a`, `cr264m` and `cr264b`, Epic 26 worktree, one at a time, all torn down. Each class ran alone in its own session call through the runner `<tmp>/claude-501/s/808540221120/scratchpad/e26/e26-cr264b-run.sh`, which reads the uncompleted analyses before and after the run. Logs: `<tmp>/claude-501/s/808540221120/scratchpad/e26/e26-cr264b-out-<stack>-<tag>-<class>.log`.
- **[Smoke] item, the mutation re-run.**
  - mutation: the `RestartItem` line removed from `OrderAndMoveTest.Unprepare` -> on the fresh stack `cr264m`, `OrderAndMoveTest` passed 2 of 2, and then `ChaseOverdueShipmentsPlanTest.TestAConfirmWhoseWriteAtTheMiddleFailsLeavesNoMarkAndIsLoggedAsFailed` was red: "the Confirm failed with no code", "the executor made its write calls and the put-back calls", and `<INVALID OREF>` at `+19`.
  - The change item's event log read "The Confirm of chase-overdue-shipments__all is refused: the plan cannot be worked: The Python packages were copied after this process loaded them".
  - The mutation was applied to the tree for `ci/stack.sh up --name cr264m` and reverted at once from a scratchpad copy. `cmp` of `git diff` before and after: identical.
- **The latent leak in `ShortTodayChaseTest`.**
  - The sequence is `<tmp>/claude-501/s/808540221120/scratchpad/e26/e26-cr264b-force.cos`. It restarts the change item, runs `OnBeforeAllTests`, sends one recompute through the gate, runs `OnAfterAllTests` and sends a second recompute.
  - mutation: the restart removed from `ShortTodayChaseTest.Unprepare` (the HEAD code, on `cr264a`) -> the first recompute was applied and the second failed, with the bridge's restart message in the change item's log. `ChaseOverdueShipmentsPlanTest` was then red at `OnBeforeAllTests` ("The command OcuDocket.Flow.Recompute was not applied: failed").
  - With the patch (on `cr264b`), both recomputes were applied, and `ChaseOverdueShipmentsPlanTest` passed 3 of 3.
- **Proof on ONE fresh stack** (`cr264b`, the patched tree), each class alone in its own call: `ShortTodayChaseTest` 2 of 2 (3 s), then `ChaseOverdueShipmentsPlanTest` 3 of 3 (150 s), then `ShortTodayPlanTest` 8 of 8 (81 s). After a restore: the patched `OrderAndMoveTest` 2 of 2 (61 s), then `ChaseOverdueShipmentsPlanTest` 3 of 3 (99 s). Every run read 0 uncompleted analyses before and after.
- **The default stack** (steps `0`, `cr264a`): the weather item does not run and has sent no message. After the install, the change item's only messages were the install's recompute and reconcile.
- **Tier 1 and checks.** `bash ci/tests/python-unit.test.sh`: 1852 tests, rc 0, no FAIL or ERROR (log `e26-cr264b-unit.log`). `bash ci/static-checks.sh`: rc 0. `ci/tests/tier-checks.test.sh`: rc 0. `tests.test_quiet_step_three`: 7 tests, OK. `git diff --name-only` names no held file.

## Auto Run Result

Status: done
Blocking condition: none

**Reviewed state (code review 1, 2026-12-14).** Where the implement-stage paragraphs below differ ("Review.", "Verification." and "Residual risks"), this paragraph supersedes them.
- **Summary.** Four review layers and the reviewer's own checks: 41 rows, grouped into 17 entries. There are 0 high, 7 medium (6 patched, 1 escalated as DW-748) and 10 low (all patched); 14 rows were rejected (`### Review Findings`).
- **The patches:**
  - Put-back read-back in the teardowns of `OrderAndMoveTest` and `ExecutorProductRefusalTest`, and in `OrderShortPartsPlanTest.EndLate`.
  - The executor guards in `ShortTodayChaseTest`.
  - The late-shape check in LATE GONE.
  - `OrderAndMoveTest` delegates `Figure`/`Dollars`.
  - `QuietStepThree` cleans up after its own error.
  - Wider DW-621 and F-3 tier 1 pins, `move-suppliers.lateness.new-short` read from `expected/`, and doc corrections (including `MoveSuppliersPlanTest`).
- **Verification.** `ReraiseTest`, which the implement record left out, ran 17 of 17. Every patched class passed alone on a fresh stack. The only red was the inherited U-249 test. `python-unit` (1852) and `static-checks` pass. New mutations are recorded under "Code review 1 record". The added tier 2 time is measured at about 1 to 2 minutes.
- **Corrections to the implement record.** Its triage log holds 23 low, 5 false, 7 patch and 22 reject rows, not "low 24, false 4". Its "3 to 4 minutes" was the plan's estimate, not a measurement.
- **High count: 0.**
- **Residual risks:**
  1. A-9 (DW-748, escalated, owner burndown): the race met no close, so the measurement says nothing of the re-raise. 32.1's own rule for that case (run 300 more once) was not followed. The forced proof, `ReraiseTest`, passes on this head. Whether A-9 counts as shown is the lead's call; Epic 34 (34-5) is the natural home.
  2. U-249's inherited red (DW-741, owner `33-1`). The orchestrator's U-249 note names Story 33.8, which has no sprint key yet.
  3. A subclass's own quiet that fails after the base's still leaves the base's quiet records until a restore. That only happens on a red run, and the row was rejected as low.
  4. Two planned mutations were never run as written (`Shape.Lay`, the shortened value).
  5. The review added one footprint extension inside Epic 26's footprint: `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls`, a doc line only (Story 26.0's move suppliers tests).

**Plan summary.**
- DW-621: one abstract `StepThreeCase` holds the eight copied helpers. The four step 3 list tests, through their cases where they have one, extend it.
- Epic 25 F-3: one `QuietFixture.QuietStepThree`, called from `StepThreeCase` and `DecisionPlanCase`, quiets every other step 3 decision and job. This covers the held `ShortTodayPlanTest` with no grant.
- New tier 2 classes: `OrderAndMoveTest` (both orders, and DW-655's reason served through `Shape.ItemOf`) and `ExecutorProductRefusalTest` (A-2 (c)).
- Extended tests:
  - `ShortTodayChaseTest` (R-8, December 14, overdue uids from a planted `deliveries.is_overdue` probe)
  - `OrderShortPartsLateTest` and `OrderShortPartsPlanTest` (R-9, labels from served values, the late gone path)
  - `OrderShortPartsListTest` (short by from `supply.part008.short`)
  - `test_order_short_parts.py` (A-2 (a), full-column rows)
  - the new `test_quiet_step_three.py`
- A-9: `ReraiseRace.Run(3,10)` ten times, on its own stack.
- Measured: after the full order, stop buying, shipping rule and short today keep every figure on both dates, and move suppliers keeps every figure except `lateness.new-short` 0 -> 1, the U-210 state (Decided 4). The README numbers are equal in both files.


**Implemented change.** `StepThreeCase` (abstract) holds the eight shared helpers and quiets the other step 3 decisions and jobs through `QuietFixture.QuietStepThree`; `DecisionPlanCase` quiets the same way; the list tests and the chase case moved onto it (`Pass` of the chase case is `PassJob`). New tier 2 tests: `OrderAndMoveTest` (both orders, served reason), `ExecutorProductRefusalTest`, the R-8 chase test, the R-9 late labels, log entry and gone path. New and changed tier 1: `test_quiet_step_three.py`, the full-column rows and the "others keep their figures" test in `test_order_short_parts.py`. README 39 line 3: the two figure markers name `step-2a-engine/supply.part00{8,4}.short`.

**Files changed.** New: `src/OcuDocket/Test/Flow/{StepThreeCase,OrderAndMoveTest,ExecutorProductRefusalTest}.cls`, `python/tests/test_quiet_step_three.py`. Edited: `src/OcuDocket/Test/Flow/{QuietFixture,DecisionPlanCase,ShortTodayListTest,MoveSuppliersListTest,OrderShortPartsCase,OrderShortPartsListTest,OrderShortPartsLateTest,OrderShortPartsPlanTest,ShortTodayChaseTest,ChaseOverdueShipmentsCase,ChaseOverdueShipmentsListTest,ChaseOverdueShipmentsPlanTest}.cls`, `python/tests/test_order_short_parts.py`, `docs/readme/39-order-short-parts.md` (granted, markers only). No product file.

**Review.** Four layers, 29 findings: 1 medium patched (F-3 pinned at source text only; now a runtime read-back and a stronger tier 1 pin), 4 low patches (header wording, hook comment, class header wrap, mutation lines), 24 rejected with reasons in the triage log; 1 item deferred (a pre-existing failure, below). Follow-up review recommended: false (one medium patched; no high).

**Verification.** See "Recorded by the implement stage" under `## Verification`: tier 1 261 OK, python-unit 1852 OK, static checks OK, repository-scanning scripts OK, every new or changed stack class passed alone on a fresh stack with 0 uncompleted analyses and 0 withdrawn candidates left, the review patch re-run on `OrderAndMoveTest`, `OrderShortPartsPlanTest`, `ShortTodayPlanTest`, `ShortTodayChaseTest`, `MoveSuppliersListTest`, `ChaseOverdueShipmentsListTest`, `ChaseOverdueShipmentsPlanTest`, `OrderShortPartsLateTest` and `ExecutorProductRefusalTest`.

**Residual risks / for the lead.** (1) A-9: the ten-run race met no close (0 closes met, 0 raised again) against 32.1's 9 and 9: the pass line holds but the measurement does not exercise the re-raise. (2) `MoveSuppliersPlanTest` has one test red at the base revision (deferred above). (3) Mutations not run as written: listed under the mutation record. (4) Footprint extensions: the files listed above outside the footprint, none held except README 39 (granted).

**Reviewed state of rework 1 (code review 2, 2026-12-14), the `[Smoke]` item.** Status above stands: `done`, no blocking condition. This paragraph replaces the rework's own; the code review 1 paragraph above stands for the rest of the story.
- **The `[Smoke]` item is fixed.**
  - The leaking class is `OrderAndMoveTest`. Its planted `ocudocket_io/zz_across_probe.py` left a change item job that had loaded the package while the file was there, and the bridge then refused that job's calls: the next class's Confirm or Approve was refused `not-open` (`ChaseOverdueShipmentsPlanTest`, `ShortTodayPlanTest`).
  - The fix is minimal and follows the siblings: `Unprepare` restarts the change item after it removes the file. Its status now reaches the class's result on every path.
  - The forward and reverse record stands (24 runs, `result=pass`). The mutation was re-run on a fresh stack and seen red.
- **The same leak in `ShortTodayChaseTest` (high, patched).**
  - It planted and removed `ocudocket_io/zz_overdue_probe.py` with no restart. Forced on a stack, a command that reached the change item during the class left the item refusing every later call.
  - Its `Unprepare` now restarts the change item after the removal.
  - Proven on one fresh stack: `ShortTodayChaseTest`, then `ChaseOverdueShipmentsPlanTest`, then `ShortTodayPlanTest`, each alone in its own call, all pass.
  - `OrderShortPartsPlanTest` is the only other probe-planting class this story changed, and it already restarts the change item.
- **The low patches:** both classes read the delete back, and `OrderAndMoveTest` keeps `Unprepare`'s status on every path.
- **Changed files:** `src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls` and `src/OcuDocket/Test/Flow/OrderAndMoveTest.cls`. No held file, no product file.
- **Summary.** 26 rows in 5 entries: 1 high (patched), 1 medium (escalated as DW-763) and 3 low (patched). 11 rows were rejected. Follow-up review: not needed, because the high is patched and proven.
- **Verification.** See "Code review 2 record". `python-unit` (1852 tests) and `static-checks` pass.
- **Residual risks:**
  1. DW-763 (escalated, owner burndown): no tier 2 check catches a class that leaves the change item stale. The next probe-planting class must restart the change item by hand.
  2. A-9 (DW-748) and U-249 (DW-741) stand as the code review 1 paragraph states them.
