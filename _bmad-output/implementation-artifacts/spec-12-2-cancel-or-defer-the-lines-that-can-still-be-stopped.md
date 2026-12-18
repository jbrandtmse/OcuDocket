---
title: 'Story 12.2: Cancel or defer the lines that can still be stopped'
type: 'feature'
created: '2026-12-09'
status: 'done'
baseline_revision: 'f2dc80c07bb1a80609ad137d7247d9d53680a3a6'
baseline_commit: 'f2dc80c07bb1a80609ad137d7247d9d53680a3a6'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-4 L149-160, AD-9 L210-240, AD-10 L242-254, AD-11 L256-267, AD-21 L414-424, AD-22 L426-444, AD-27 L492-506; Conventions rows "Items of step 2a" L548, "Press answer sentence" L549, "Decision call path" L550 only)'
  - '{project-root}/_bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/addendum.md (section 8 only, L484-520: the data API test)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-12-6-fix-forward-the-integrated-tier-2-red-epic-13-s-shippingrule.md (Verification "Setup" only: fresh tree, stack, class call C, snapshot)'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** "Stop buying" is raised (Story 12.1), but its kind has no `plan`, so approving cancel, defer or keep cannot act. A defer would not move the value on order either, because `deliveries.on_order` reads only the order's requested date, and the orders behind the 172 lines also hold lines of other parts. And since Story 12.7's set-aside, a two-price part can make another part's line on a part-shipped order stoppable (DW-514).

**Approach:** Add `plan` to `kinds/stop_buying.py`, following `kinds/shipping_rule.py` `plan` and Epic 10's test kind:
- cancel: one set row per stoppable line, status `Cancelled`;
- defer: one set row per stoppable line, moving that line's requested ship and delivery dates to the first day after the horizon;
- keep: no rows.

`on_order` reads a line's own requested delivery date where the line has one, with the line date columns added to both instance readers. The stop rule also requires the order's own status to be `Open`. Tests prove all or nothing in tier 2 and the cancel Approve end to end in tier 3. The story also closes DW-485, DW-478 and the failed settle and confirm write tests.

## Boundaries & Constraints

**Always:**
- The plan is worked when the command runs, from the tables it is given, over the same stoppable lines `detect` finds (`_worked`). Rows are ordered by requested ship date, part, then line uid. It goes through `plugins.plan` and `items.check_plan` (AD-11).
- Cancel sets `{"status": deliveries.CANCELLED}` (`"Cancelled"`, as the addendum section 8 test did). Defer sets `{"requestedShipDate": D, "requestedDeliveryDate": D}`, where D is the horizon plus one day (`2027-02-01` at the default horizon). It moves line dates and never order dates. Every row's object is `PurchaseOrderLine`.
- `deliveries.on_order`: a line's `requested` is its own requested delivery date when recorded, otherwise its order's. No supplied figure changes: no supplied line records a date. Every `expected/` file stays byte-identical.
- The stop rule: stoppable only when the order's own `Status` is `Open` AND no supply shipment line ships any line of the order (DW-514). On the supplied tables, the 1,360 orders that are not `Open` are exactly the 1,360 with a shipped line, so no figure moves.
- Figures come only from `expected/` (AD-21). The executor, its 5 s bound, `Press.Deadline`, `Budget` and `Client.Timeout` stay unchanged. No per-row product call is added to the executor path.
- Tests that raise the real step 2a decisions close or quiet what they raise (Story 12.6 pattern; DW-507). Every class leaves `^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, the dataset setting and the analysis item's process instances as it found them.
- Constant SQL only (U-130). AD-3: instants only from `Core.Clock.Now()`; durations only from `Core.Clock.Ticks()`.

**Never:**
- Edit any `engine/**` file other than `deliveries.py`, any `contract/**` file, or any Flow class beyond the grants: `Approve.cls` and `Confirm.cls` get one code line each (plus the DW-478 doc lines in `Approve.cls`), `Lists.cls` gets the order-line literal only, and `Action.cls` is under the Flow grant.
- Change `_Check.rows` in `items.py`, the `SC_Data.Product` reader entry, `stock.py` or `plugins.py`.
- Edit a contended path or an Epic 16 test file: `CandidateKpiFixture`, `ApproveTest`, `MinimumDaysTest`, `SettingsAreaTest`, `KpiReaderTest`, `ApproveFlowTest`, `MinimumDaysFlowTest`, `OnTimeTest`, `ShippableStockTest`, `StepOneCase`, `ShippingRuleCase`, `ShippingRuleTest`.
- Add `.result` keys for defer or keep (new public text). Without one, the answer serves the option's name (Conventions row "Press answer sentence").
- Superset or BI text. Tier 2 or tier 3 on a dev slot.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Cancel plan, Dec 11 | supplied tables, option `cancel` | 172 set rows on `PurchaseOrderLine`, each `{"status": "Cancelled"}`, in row order. The line uids are exactly the rows' lines. Applied to the tables in memory, `supply` gives covered on-order value `stop-buying.after.value` (72437.00) | none |
| Defer plan, Dec 11 | option `defer` | 172 set rows, each `{"requestedShipDate": "2027-02-01", "requestedDeliveryDate": "2027-02-01"}`. Applied in memory: the same after value, and every other line of those orders is still on order | none |
| Keep plan | option `keep` | `{"operations": [], "logRecord": None}` | none |
| Unknown option | `relax-14` | `ValueError` naming it, a `PluginError` through `plugins.plan` | refused |
| Monday | Dec 14, cancel and defer | 166 rows; after value 86719.50 | none |
| Line date own | a line with `RequestedDeliveryDate` 2027-02-01, its order 2026-12-20 | `on_order` gives `requested` 2027-02-01, and the line is out of the window | none |
| Line date empty or absent | `""`, or no such key (the CSV reader) | the order's date | none |
| Line date malformed | `"soon"` | `ValueError` naming the purchase order line | raises |
| DW-514 | supplied plus one PART005 line at a second price (then PART008) | stoppable lines = the supplied run's minus PART005's (or PART008's). No PART007 (or PART009) line is added | none |
| PartialShip order, no shipment line | small made-up tables | not stoppable; still on order | none |
| Forced failure partway (tier 2) | the real cancel or defer plan; fault at row 86, then at row 172 | outcome `failed`; every one of the 172 lines reads back through the data API as before; the journal is empty; changes are not stopped | put-back |
| Settle write fails (tier 2) | Approve `keep`; the writer refuses `RecordSettled` | outcome `applied`; log entry written; record still open; one event log error "could not be settled" | logged |
| Confirm write fails (tier 2) | Confirm of the test job; the writer refuses `RecordConfirmed` | outcome `applied`; rows applied; event log error "could not be confirmed" | logged |
| Effect value over the cap | an effect figure written in 17 characters | `ValueError` naming the uid and the field | refused at detect |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/stop_buying.py` -- `_orders` (L75-79, add `status`), `_worked` (L92-120, stop rule L107-111), `_rows` sort key (L163; the plan uses the same order), `_options` (L183). There is no `plan` yet.
- `python/ocudocket/kinds/shipping_rule.py:221-230` -- the sibling `plan(tables, context, candidate, option)`: keep gives `[]` operations, and an unknown option raises `ValueError`. Contended: read only.
- `python/ocudocket/plugins.py:284-318` `plan` (set-aside first, `items.check_plan`). `items.py:501-549` `check_plan`: set rows need non-empty `values` of str, int, bool or None. Any object name is allowed.
- `python/ocudocket/engine/deliveries.py` -- `CANCELLED` (L25), `purchase_order_lines` (L88-102, add `requested` from `row.get("RequestedDeliveryDate")` through `sales._date_part(..., "purchase order line", "requested delivery date", uid)`), `on_order` (L105-124: `line.get("requested") or order["requested"]` at L123; update the doc L106-110 and the module doc L10-13).
- `python/ocudocket/engine/supply.py:33-37,120-121` -- `_arrival_day` and `_on_order_in_window` read `requested`. Unchanged.
- `python/ocudocket_io/tables.py:22-29` -- order-line entry. Add `"requestedShipDate": "RequestShipDate", "requestedDeliveryDate": "RequestedDeliveryDate"`, and update the module doc (L1-7): a mapped header the dataset files do not carry.
- `src/OcuDocket/Flow/Lists.cls:327-328` -- the order-line literal gets `, requestedShipDate, requestedDeliveryDate`. These are the SQL names on `SC_Data.PurchaseOrderLine` (`SC.Core.Data.OrderLine`, no SqlFieldName). Pinned by `python/tests/test_lots_source.py` `ListsSqlTest` (L172, L182), `test_readers.py:138-182` (the literal map) and `Test/Flow/ListsReaderTest.cls:37`.
- `python/ocudocket_io/agreement.py:50-52` `_cells` and `python/tests/fake_instance.py:16` `inverted_query` -- both index CSV rows with `row[header]`. The supplied `purchaseOrderLines.csv` has no date headers, so both raise KeyError once the map grows. A header the CSV row does not carry reads as `""` (agreement), and as NULL (fake instance). `Test/Rules/ReadersTest.cls:28` runs `agreement:differences` on a stack.
- `src/OcuDocket/Flow/Action.cls:24-25` -- `Parameter Executor` is the sibling seam. Read-only: the pattern; per the Ruling, `Parameter Writer` is declared in `Approve.cls` and `Confirm.cls`, not here.
- `src/OcuDocket/Flow/Approve.cls:88` and `Confirm.cls:81` -- `##class(OcuDocket.Flow.CandidateWriter).RecordSettled/RecordConfirmed(...)` becomes `$ClassMethod(..#Writer, "RecordSettled"|"RecordConfirmed", objectName, uid, .written)`. The existing `$$$LOGERROR` at `Approve.cls:89` and `Confirm.cls:82` stays. The `Approve.cls:9-11` doc describes the old oldest-pending match: rewrite it from `Action.PressOf`'s doc (`Action.cls:43-49`).
- `src/OcuDocket/Flow/CandidateWriter.cls:259-269` -- `RecordSettled`, `RecordConfirmed` (ClassMethods).
- `src/OcuDocket/Flow/Shape.cls:363-397` `ResultSentence` -- uses `<kind>.option.<id>.result`, else the option's `.name`. `Api/Decisions.cls:110` `Pressed` passes `option.effect.%ToJSON()` into `Store/Press.StatedEffect` (MAXLEN 1024, `Store/Press.cls:24`). `Api/Decisions.cls:124-129` gives `remaining` from `decisions.left.none|one|many`. "Done." is the screen's `press.notice.done`.
- `python/ocudocket/items.py:28-31` (the cap doc) and `_Check.effect` (L344-354) -- DW-485 goes here, never `_Check.rows`.
- `src/OcuDocket/Text/StopBuying.cls` -- the catalog. Its doc (L7-8) says it holds no result. `python/tests/test_stop_buying_catalog.py:113-114` asserts that no `.result` exists, so change it to: cancel's only. `rendered` helper is at L88.
- Tier 2 siblings:
  - `Test/Flow/ShippingRulePlanTest.cls`: `XData` command `ZzShippingCommand` (L58-), `PlanOf` (L247-256, `ocudocket_io.recompute:plan`), `Press` (L295), `Approve` (L314), `Calls`, `RestoreDataset` (L233), forced failure L349-376.
  - `Test/Flow/ExecutorTest.cls`: `Canon` (L122), `Snapshot` (L142), `Calls` (L158), `JournalRows` (L93), `Test172…` (L613-631).
  - `Test/Flow/ExecutorFixture.cls`: `^OcuDocket.Test("executor","fail",k)`.
  - `Test/Api/ShippingRuleCase.cls`: `Kind`/`KindUid` overridable, `Raise` (L140), `Clean` removes both real records and issues (L127-136).
  - `Test/Flow/StopBuyingListTest.cls`: a stop-buying subclass of `ShippingRuleCase`.
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` -- `XData CommandSource` (L45-, `Parameter Executor` L50). The log-fail and fill-fail tests (L620, L643) are the pattern for the confirm-write test. Not an Epic 16 file.
- Tier 3 siblings:
  - `ci/tier3/shipping-rule.test.sh`: press (L221-222), answer sentence and `remaining` (L294-317), settled stays (L238-247), restore and re-open (L249-284).
  - `ci/tier3/approve.test.sh:97-122` and `Tier3/Flow/ApproveFlowTest.cls:368-383` `Facts`: state, issue status, entries, channel.
  - `ci/tier3/remove-expired-stock.test.sh`: log entry effect through `/v1/log` (~L280-290), task checks (L298-330).
  - Task check endpoints: `/v1/kpis/task-checks`, `/v1/lots/next-expiring/task-check`, `/v1/humidity/task-check`, with `mark` `matches|changed|differs`.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/kinds/stop_buying.py`:
  - Add `plan(tables, context, candidate, option)` per Boundaries. Ops come from `_worked(tables, context)["stoppable"]` in `_rows`' order. D is `date.fromisoformat(horizon) + 1 day`. An unknown option raises `ValueError`.
  - Add the `Open` order-status condition (`_orders` reads `row["Status"]`).
  - Update the module doc: plan, the status rule, the line-level defer.
- `python/ocudocket/engine/deliveries.py` -- the line's own requested delivery date wins (Code Map). This is granted.
- `python/ocudocket_io/tables.py`, `src/OcuDocket/Flow/Lists.cls` -- the two line date columns, in both (granted).
- `python/ocudocket_io/agreement.py` `_cells`, `python/tests/fake_instance.py` -- a header the CSV row lacks compares as an empty cell. A non-empty instance cell against it is still a difference. Footprint extension.
- `python/ocudocket/items.py` -- DW-485:
  - Add `EFFECT_VALUE = 16`. `_Check.effect` refuses a figure whose value as written (the money string, the integer of a number or count, the date) exceeds it, naming the uid and the field.
  - Restate the cap doc (L28-31): what detect bounds (lines, values) and what each kind's catalog test bounds (rendered name at most 80 characters, figure text at most 32).
  - Footprint extension; `_Check.rows` is untouched.
- [Ruling] `src/OcuDocket/Flow/Action.cls` is NOT edited (not granted to 12.2). Instead `Approve.cls` and `Confirm.cls` each declare their own `Parameter Writer = "OcuDocket.Flow.CandidateWriter";` (one doc line), beside their one changed call line.
- `src/OcuDocket/Flow/Approve.cls` -- `Parameter Writer` (above) and one code line (`$ClassMethod(..#Writer, "RecordSettled", …)`), and the DW-478 doc fix of step 1 (press id match).
- `src/OcuDocket/Flow/Confirm.cls` -- `Parameter Writer` (above) and one code line (`$ClassMethod(..#Writer, "RecordConfirmed", …)`).
- `src/OcuDocket/Text/StopBuying.cls`:
  - Add `"stop-buying.option.cancel.result": "You canceled {lines}."`, which renders "You canceled 172 purchase order lines." (`key-decision.html`, EXPERIENCE L972).
  - Change the doc line (L7-8) to say the catalog holds only cancel's result.
- `src/OcuDocket/Test/Flow/WriterFixture.cls` (new) -- extends `OcuDocket.Flow.CandidateWriter`. `RecordSettled` and `RecordConfirmed` answer an error, writing nothing, while `^OcuDocket.Test("writer","fail")` is set; otherwise they call `##super`. This follows `ExecutorFixture`.
- `python/tests/test_stop_buying_plan.py` (new), tier 1, both dates:
  - Plans per the matrix, through `plugins.plan` and directly, with the uids equal to the line rows' lines in order.
  - Applying cancel or defer to the tables in memory gives the expected after value through `supply.supply`, and every other line of those orders stays on order.
  - Keep gives no rows. An unknown option is refused.
  - The plan's line count and value equal `expected/` (172 and 343457.50; 166 and 329175.00).
- `python/tests/test_stop_buying.py` -- EdgeTest: the PartialShip-without-shipment-line edge and DW-514 (PART005, PART008), following `test_unpriced_part.py`'s `line`/`plus` helpers.
- `python/tests/test_engine_deliveries.py` -- the three line-date rows of the matrix, plus `purchase_order_lines`' new key.
- `python/tests/test_readers.py`, `test_agreement.py` -- the map literal; a mapped header the CSV lacks agrees with an empty instance cell and differs from a filled one.
- `python/tests/test_items.py` -- an effect value of 16 characters passes, 17 is refused.
- `python/tests/test_stop_buying_catalog.py`:
  - Only `cancel.result` exists, and it renders word for word.
  - The effect name renders in at most 80 characters, and each served line fits the 250-character budget of `items.py`'s doc on both dates.
- `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` (new, tier 2, STACK ONLY):
  - It extends `ShippingRuleCase` with `Kind`/`KindUid` set to stop-buying and `QuietStopBuying = 0`, as `StopBuyingListTest` does.
  - Its `XData` command is `ZzStopBuyingCommand Extends OcuDocket.Flow.Approve`, with `Executor = ExecutorFixture`, `Writer = WriterFixture`, and `AwaitAction` overridden (ShippingRulePlanTest pattern).
  - Its methods:
    - (1) the instance's `PlanOf("cancel")` and `PlanOf("defer")` give 172 set rows on `PurchaseOrderLine`, each naming a line that exists through the data API, with the values of the matrix, in the order of the served rows;
    - (2) for cancel and for defer, a fault at row 86 and at row 172 makes the run fail, and each of the 172 lines' `ExecutorTest.Canon` equals its before value, with the journal empty and changes not stopped;
    - (3) an Approve of `keep` through the gate is applied, changes no row, settles the record and writes one log entry;
    - (4) an Approve of `keep` with the writer failing follows the matrix.
  - `PlanOf` is an 8-line copy of `ShippingRulePlanTest.PlanOf` with this class's `Kind` (its only home would be `ShippingRuleCase`, an Epic 16 file). `Clean` removes both real records (inherited).
- `src/OcuDocket/Test/Flow/ConfirmTest.cls` -- its `XData` command adds `Parameter Writer = "OcuDocket.Test.Flow.WriterFixture";`, plus one method for the confirm-write row of the matrix. It kills the node in teardown. Footprint extension.
- `ci/tier3/stop-buying.test.sh` (new), following `shipping-rule.test.sh`:
  1. Read the open decision. Press `cancel` with its amount as `sam` (screen channel), and validate the answer against `approveDecision`.
  2. Check the answer. The sentence equals the rendered `cancel.result`. The effect is one line, "Value on order for covered parts", before `supply.covered.on-order.value` and after `stop-buying.after.value`, both from `expected/`. `remaining` equals the `decisions.left.*` count.
  3. Join the parts as the screen does: `press.notice.done`, the sentence, then "name: before → after." and `remaining`. The result equals the AC's string.
  4. Check the record (`ApproveFlowTest.Facts`): `settled`, issue `closed`, one entry. `/v1/log`'s entry keeps the same effect.
  5. Check that 172 lines read `Cancelled` by SQL.
  6. Run a recompute and a reconcile: the record is still settled, with no new issue.
  7. Read every row of the three task-check calls: each `mark` is `matches`, and each value is unchanged from before the press.
  8. Run `ci/stack.sh restore` and poll `/v1/status`. The decision is open again, its served figures equal `expected/` (172 lines, $343,457.50), and no line reads `Cancelled`.

  The script ends restored.

**Acceptance Criteria:**
- Given the cancel option, when `plan` runs, then it returns one set row per stoppable line on `PurchaseOrderLine` setting `status` to `Cancelled`, 172 rows on December 11 (tier 1 and the instance's plan, tier 2).
- Given the defer option, when `plan` runs, then each stoppable line's requested ship and delivery dates move to the first day after the horizon. `on_order` reads the line's own date, so the value on order for covered parts falls to `stop-buying.after.value`, and the orders' other lines stay on order.
- Given the keep option, when it is approved, then `plan` returns no rows (tier 1), no line changes, the decision is settled and one log entry is written (tier 2).
- Given the cancel and the defer plan applied through the executor with a fault partway (rows 86 and 172), when the put-back finishes, then every one of the 172 lines reads back as before through the data API (tier 2).
- Given a fresh list on a tier 3 stack, when cancel is approved with its amount, then the screen's notice from the answer reads "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00." followed by the remaining-decisions sentence. The log entry keeps the same effect, the product's issue is closed, and the decision stays settled through a recompute and a reconcile.
- Given that cancel, when the three task-check calls are read, then every row still reads `matches` with its value unchanged.
- Given a restore after the Approve, when the list is read, then "stop buying" is open again with the figures of `expected/`, and no line is canceled.
- Given Approve (keep) and Confirm with the writer seam failing, when `RecordSettled` or `RecordConfirmed` fails after the apply, then the outcome is `applied` and the error is in the event log (Story 12.4's matrix row), with one test in each command.
- Given the supplied tables plus one PART005 (or PART008) line at a second price, when `detect` runs, then no other part's line becomes stoppable (DW-514). Every supplied figure is unchanged on both dates.
- Given an effect figure whose value is written in more than 16 characters, when `detect` checks the item, then it is refused naming the uid and the field (DW-485). Stop buying's effect line fits the per-line budget.

### Review Findings

Code review cr-1, 2026-12-09 (layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; tier full-opus). Each line: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] Tier 2 states the expected figure 172 as `Parameter Lines` (AD-21; Boundaries "Figures come only from `expected/`") [src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls:39] — high | low (test only; reads `stop-buying.stoppable.lines` through `StopBuyingListTest.Figures`) | in-story | clear
- [x] [Review][Patch] No test pins the agreement's narrowing to `tables.OPTIONAL`: with `OPTIONAL` emptied the `KeyError` comes from `fake_instance.py` before `agreement._cells` runs, so the recorded mutation line is not true [python/tests/test_agreement.py:45] — medium | low | in-story | clear
- [x] [Review][Patch] The keep test's "no line changed" can compare two empty reads: no `absent` or plan-size assertion (Rule 19) [src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls:350] — medium | low | in-story | clear
- [x] [Review][Patch] The defer-in-full test clears both line dates without checking that the lines recorded none (state it did not create; on a failure it leaves dates cleared) (Rule 19 hermeticity) [src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls:327] — medium | low | in-story | clear
- [x] [Review][Patch] The tier3 timeout message's total leaves out `tier3_stopbuy` (prints 121 where the check needs 127) [ci/tests/package-files.test.sh:475] — low | low | in-story (footprint extension) | clear
- [x] [Review][Patch] Four tier3 "without the term" mutants keep values worked from an older total (114, 116, 113 and 81 against 127) [ci/tests/package-files.test.sh:653-680] — low | low | in-story (footprint extension) | clear
- [x] [Review][Patch] `ci/tier3/stop-buying.test.sh` is mode 100644; every other tier 2 and tier 3 script is 100755 [ci/tier3/stop-buying.test.sh] — low | low | in-story | clear
- [x] [Review][Patch] The DW-514 second-price test runs on Friday only [python/tests/test_stop_buying.py:289] — low | low | in-story | clear
- [x] [Review][Patch] The DW-485 doc says each kind's catalog test bounds its rendered effect; only stop buying's does [python/ocudocket/items.py:30-33] — low | low | in-story (footprint extension) | clear
- [x] [Review][Patch] Approve's step 1 doc (DW-478) says the product's call matches by press id; `Action.PressOf` does [src/OcuDocket/Flow/Approve.cls:9-11] — low | low | in-story (granted doc lines) | clear
- [x] [Review][Patch] Rule 19: AC6 (task checks) has no `mutation:` line; QA's fault injection shows the `cmp` of the rows is the pin [spec `## Verification`] — low | low | in-story | clear
- [x] [Review][Patch] Rule 19: AC10's per-line budget clause has no `mutation:` line [python/tests/test_stop_buying_catalog.py:122] — low | low | in-story | clear
- [x] [Review][Defer] `StopBuyingPlanTest.Press`, `Approve` and `PlanOf` are verbatim copies of `ShippingRulePlanTest`'s; their one home is `ShippingRuleCase`, an Epic 16 file [src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls:135,213,231] — deferred: DW-518, Rule 2 forced copy, routed owner=burndown | medium | low | out-of-footprint | spec-bound
- [x] [Review][Defer] `StopBuyingPlanTest.QuietOther` repeats the withdrawn-record shell of `CandidateKpiFixture.QuietKinds` and `PackFirstListTest.QuietReal` [src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls:112] — deferred: occurrence on DW-509 | medium | low | out-of-footprint | spec-bound
- [x] [Review][Defer] The README part's rule names neither a line's own requested delivery date nor the order's Open status; it holds for the supplied dataset, and a change is public text outside this spec [docs/readme/37-stop-buying.md:7] — deferred: DW-519, wontfix-accepted with reopen_if | low | low | in-epic | spec-bound

**Rejected:**
- low: the defer instant `DeferredTo` is a literal - it is the plan's input worked from the manifest's horizon, not a figure of `expected/`; tier 1 pins the horizon.
- low (auditor, blind): the tier 2 row-order check compares only ship date and units - tier 1 `test_the_rows_name_the_lines_of_the_decisions_rows_in_the_same_order` pins the exact order through the same `_in_row_order`, which the instance runs.
- low (auditor, blind): `ci.yml` and `package-files.test.sh` will conflict with Epics 16 and 17 at integration - known to the lead; not a code defect.
- low (auditor): slot A holds about 270 of this worktree's classes - not a code finding (noted for the lead).
- low (blind): the stop rule never reads a line's own requested ship date - spec-bound, Design Notes (d): only defer writes line dates, and a deferred line leaves the window.
- low (blind): tier 2 does not read the covered on-order value after a defer on the instance - AC2's value and other-lines clauses are tier 1 over the same engine; the tier 2 test shows the instance reader carries the line date, and ReadersTest shows both readers agree.
- low (blind): the Auto Run Result still says AC6 has no code mutation - the fix edits build-auto's result text; AC6's mutation line is written under this review instead.
- false (gap): three AC5 clauses have no mutation line - Rule 19 asks one demonstrated mutation per AC, and AC5 has three.
- low (edge): the tier 3 notice uses `%d` and a fixed plural - the supplied dataset's figure on the script's date is 172, so a count of 1 or 1,000 is not reachable.
- low (edge): the fault test arms its last row without checking the plan's size - reachable only when the plan is already wrong, which test (1) of the class reports; the fix adds a guard.
- low (edge): a 120 s `Gate.Send` timeout could clear the writer switch while the Approve runs - a keep Approve with `AwaitAction` overridden makes no executor or product call; the sibling uses the same call.
- low (own): the header comment of `package-files.test.sh` (line 43) lists stale mutant values (20, 29, 81, 106 or 108) - stale since Story 13.2, on a line this story does not change; left to keep the conflict surface with Epics 16 and 17 small.

## Spec Change Log

- Spec gate (lead ruling, decide): `Action.cls` is not granted to Story 12.2 (the orchestrator's Flow grant names it for 12.0 and 12.1 only), so the `Writer` seam is declared in `Approve.cls` and `Confirm.cls` themselves, the two granted files. Every mention of `Action.cls` / `Action.Writer` in this spec reads as that.

## Review Triage Log

### 2026-12-09 - Review pass
- verdicts: 34 findings - high 0, medium 10, low 17, false 7, maybe-false 0
- findings:
  - `[medium]` `[patch]` (blind) tier 3 timeout not raised for the new stack-installing script - `ci.yml` tier3 `timeout-minutes` 121 to 127 with its comment term (stop_buying_seconds 169 s measured, twice, rounded up to 6), and `ci/tests/package-files.test.sh` gets `tier3_stopbuy` plus a mutant for the missing term; the test passes.
  - `[medium]` `[patch]` (blind) the agreement and the fake instance read a missing CSV header as empty for every mapped column - narrowed to `tables.OPTIONAL` (the order line's two date headers); a new test shows an emptied `OPTIONAL` raises `KeyError`.
  - `[medium]` `[patch]` (blind) defer never applied in full and read back through the instance - `StopBuyingPlanTest` gets a fifth test: the defer plan is applied through the fixture, the instance reports no decision to plan (the lines left the window), the dates are cleared and every line reads as before.
  - `[low]` `[reject]` (blind) spec note (h) stale after (i) - the fix is to edit this build's spec text, and (i) records the measured result.
  - `[low]` `[reject]` (blind) `OPEN = "Open"` repeated beside deliveries' own status test - the spec names the literal status, and `deliveries.purchase_orders` keeps no constant for it; no named harm.
  - `[low]` `[reject]` (blind) tier 2 literals 172, the defer instant and rows 86/172 - they are the story's AC figures; the absolute Cancelled count is patched under the verification-gap row.
  - `[low]` `[reject]` (blind) tier 3 script can pass on empty inputs in a few places - each empty read already records its own FAIL earlier in the script; the `jq` function name matches the sibling scripts.
  - `[false]` `[reject]` (blind) `plan` leaves `candidate` unused - the signature is the plug-in's (`plugins.plan`); the spec says the plan is worked when the command runs, and with nothing stoppable the instance answers found false (the new tier 2 test shows it).
  - `[low]` `[reject]` (blind) two doc lines past the wrap - `ci/static-checks.sh` passes; cosmetic.
  - `[false]` `[reject]` (blind) `Parameter Writer` copied into Approve and Confirm - the lead's spec-gate ruling (Spec Change Log): `Action.cls` is not granted to this story.
  - `[false]` `[reject]` (blind) Approve's header describes `PressOf` differently - `Action.PressOf`'s own doc says the same: the press record is the one its PressId names.
  - `[low]` `[reject]` (edge) a malformed line date on a cancelled line aborts the pass - the matrix row requires `ValueError` naming the line.
  - `[medium]` `[patch]` (edge) a missing CSV header is hidden for every mapped table in the agreement - same root cause as the second blind row; narrowed to `OPTIONAL`.
  - `[medium]` `[patch]` (edge) the same in `fake_instance.py` - narrowed to `OPTIONAL`.
  - `[false]` `[reject]` (edge) plan with no stoppable line settles an empty plan - the instance's plan answers found false for it (measured in the new tier 2 test), and the Approve refuses.
  - `[low]` `[reject]` (edge) a horizon that is not a date raises a raw error - the horizon is the manifest's, read by `detect` first.
  - `[low]` `[reject]` (edge) the `Open` match is exact - the status comes from the product's own column; no named harm.
  - `[false]` `[reject]` (edge) the new effect-value refusal may reject another kind - every kind's detect test and the full tier 2 run are green.
  - `[false]` `[reject]` (edge) a Decimal in exponent form - effect values are strings or integers.
  - `[low]` `[reject]` (edge) the first 200 after a restore may be the old instance - the script follows the sibling scripts' pattern and then reads the record, which would read settled.
  - `[medium]` `[patch]` (edge) the fixed `sleep 5` after the reconcile - the script polls every 2 s up to 10 times until two reads of the snapshot agree.
  - `[false]` `[reject]` (edge) scratch tree left behind by the script - Rule 22: temporary files stay in the scratchpad.
  - `[low]` `[reject]` (edge) the steps file write is unchecked - the tree's `release` folder always exists in an assembled tree.
  - `[low]` `[reject]` (edge) a failed session reads as an unsettled record - the next checks fail with their own messages.
  - `[low]` `[reject]` (edge) a failing assertion leaves lines changed in the fault test - the class's clean-up and the next test's reads cover it; not user-reachable.
  - `[low]` `[reject]` (edge) the second-price test compares no figure - the supplied figures are pinned by `test_expected` and `test_reference_figures`.
  - `[medium]` `[patch]` (edge) the missing-header claim is true only when the instance cell is non-empty - the narrowing to `OPTIONAL` makes the claim hold for every other column.
  - `[medium]` `[patch]` (gap) the effect-value bound is tested for money only - `test_items` now builds number and count figures of 16 and 17 characters, both groups and sides; a date is always 10 characters, so it cannot exceed the bound.
  - `[medium]` `[patch]` (gap) defer never read back through the instance reader - same fix as the third blind row.
  - `[medium]` `[patch]` (gap) the fixed 5 s wait in the tier 3 stays check - same fix as the sleep row.
  - `[low]` `[patch]` (gap) an absolute Cancelled count of 0 in the fault test - the test reads the count before and compares to it.
  - `[low]` `[reject]` (gap) a weak `AssertNotEquals` in the confirm test - the same test's lines and event log assertions carry the check.
  - `[low]` `[patch]` (gap) the spec's Auto Run Result read ready-for-dev - rewritten at finalize.
  - `[low]` `[patch]` (gap) missing mutation lines - 13 mutations added to `## Verification` and run (keep, unknown option, empty and malformed line dates, agreement filled cell and `OPTIONAL`, catalog wording, reader map, effect bound for number and count, defer readback on a stack, tier 3 lines and reset); AC6 is recorded as not demonstrable by a code mutation.

## Design Notes

**Ruling (lead, spec gate, decide):** `Parameter Writer` goes in `Approve.cls` and in `Confirm.cls` (each its own declaration plus its one changed call line), not in `Action.cls`: the grant for this story names only the one-line seams in those two files, and an edit of another existing Flow class would be an orchestrator question. The copy of one parameter in two siblings is forced by the grant (Rule 2 reason). `Approve.cls` is also edited on Epic 16's branch: keep the edit to the declaration, the call line and the DW-478 doc lines, so the later integrate-forward is a plain union. Checked 2026-12-09: Epic 16 and 17 do not edit `Confirm.cls`, `Lists.cls`, `tables.py`, `deliveries.py`, `items.py`, `agreement.py`, `fake_instance.py` or `ConfirmTest.cls`. The result text "You canceled {lines}." is specified (UX-DR91, `key-decision.html`): decide. The CSV reader change (a missing CSV column reads as an empty cell) is accepted as planned; the reviewer checks it against AD-21.

**Architecture decisions:**
- AD-4: the plan reuses `_worked`, so it adds no engine function. `deliveries.on_order` stays the one "on order".
- AD-9: Approve's order of events. Keep is a leave-as-is: no plan call.
- AD-10: the press record.
- AD-11: plan rows, one executor, all or nothing; the 5 s bound is unchanged.
- AD-13: the executor is the only writer.
- AD-15: one result key; the server renders.
- AD-21: `expected/` only; both readers agree.
- AD-22: tiers.
- AD-27: settled does not come back before a restore.
- AD-28: nothing is added to `contract/`, `Api` or `web/`.
- Conventions rows: "Items of step 2a", "Press answer sentence", "Decision call path", "Clock and context".
- F-13: no AC contradicts an AD.

**Decided in-stage:**
- (a) Settle and confirm seam: `Parameter Writer` in `Action.cls` (Flow grant), read by one line each in `Approve.cls` and `Confirm.cls`. This mirrors `Parameter Executor` and `ExecutorFixture`. A method wrapper would need two Action methods for the same effect.
- (b) Keep's settle-and-log and the settle-failure test are tier 2, through a gate Approve (`ShippingRulePlanTest` pattern). This keeps tier 3 to the one cancel Approve plus its restore.
- (c) DW-485 takes the lead's option (b), the smaller of the two:
  - `items.py` bounds what detect can see: the effect figure value is at most 16 characters, and the 4-line cap stays.
  - Rendered names and texts are catalog output, which the core cannot see. Each kind's catalog test bounds its own (stop buying here, at 80 and 32).
  - A longer rendered effect is refused at `Store.Press.Begin` before anything changes (`PressTest`), so it fails safe.
  - The tier 3 cancel presses the real rendered effect through `Decisions.Pressed`.
- (d) The stop rule keeps the order's requested ship date. A deferred line has its own ship date but also leaves the window, so that date is never read; no figure changes.
- (e) A CSV header the files lack reads as empty in the agreement. It is still falsifiable: if the loader filled a line date, the instance cell would differ. ListsReaderTest and ReadersTest prove it on a stack.
- (f) The status value is `Cancelled` (`deliveries.CANCELLED`). ExecutorTest's lowercase `cancelled` is its own synthetic data.
- (g) The notice's "Done." and composition are the screen's (`press.notice.done`, `approve-notice.component.ts`). Tier 3 checks the API parts and joins them as the screen does.
- (i) Measured on `s122` (h, first item): the data API refuses a bare date for a line's `requestedShipDate` (`2027-02-01`, and `2027-02-01 00:00:00`: coded error `internal`) and accepts `2027-02-01T00:00:00Z` and `2027-02-01T00:00:00`, which it reads back as `2027-02-01T00:00:00Z`. Defer therefore sets both line dates to `<horizon + 1 day>T00:00:00Z` (`2027-02-01T00:00:00Z` at the default horizon). `on_order` reads the date part, so every figure is as the matrix states; only the written form differs from the matrix's `2027-02-01`. Setting a line date to `""` clears it (the key is absent again), so the put-back of a line with no date reads back as before. The loader leaves the line dates NULL (the second measure of (h): no line reads a date on a fresh install).
- (h) Measure on `s122` before relying on them:
  - the data API's accepted form for a `%DateTime` line date (inference: `YYYY-MM-DD`; if refused, use the form the product returns, and record it);
  - that the loader leaves the line dates NULL.

**Ledger inbox:**
- DW-478: addressed by the Approve.cls task.
- DW-485: addressed by the items.py task, the catalog test and decision (c).
- DW-514: addressed by the stop-rule task and the PART005/PART008 tier 1 test.
- None is declined.

**Integration / reuse (Rules 1, 2):**
- No new service. Consumes: `supply`, `deliveries`, `plugins.plan`, `recompute.plan`, `Flow.Approve`, `Executor`, `Shape.ResultSentence`, `Api.Decisions`.
- Consumed-by: Story 12.3 (none). Integration ACs: AC 4 (executor) and AC 5 (the issue flow over the real kind).
- Siblings extended: `shipping_rule.plan`, `ExecutorFixture` (WriterFixture), `ShippingRulePlanTest`, `shipping-rule.test.sh`, and the `ConfirmTest` log-fail methods.
- Copy: `PlanOf`, 8 lines (reason above).

**Footprint extensions planned (report):**
- `python/ocudocket/items.py`
- `python/ocudocket_io/agreement.py`
- `python/tests/fake_instance.py`
- `python/tests/test_engine_deliveries.py`
- `python/tests/test_readers.py`
- `python/tests/test_agreement.py`
- `python/tests/test_items.py`
- `src/OcuDocket/Test/Flow/ConfirmTest.cls`
- `src/OcuDocket/Test/Flow/WriterFixture.cls`
- `ci/tier3/stop-buying.test.sh`

## Verification

**Setup:** Every call exports `TMPDIR=<stage scratchpad>`. The fresh tree `D` (`ocd-122`), stack `s122` (`OCD_STACK_CAP=8 bash ci/stack.sh up --name s122 --from "$D"`), class call C and snapshot N are as in spec 12.6's Verification "Setup", with `s122`. One stack at a time, never slot A, and `s122` is down before returning. Tier 1 runs from `python/` as `PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest <modules>`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/clock.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) the tier 1 modules `tests.test_stop_buying_plan tests.test_stop_buying tests.test_stop_buying_catalog tests.test_engine_deliveries tests.test_engine_supply tests.test_readers tests.test_agreement tests.test_lots_source tests.test_items tests.test_unpriced_part tests.test_expected tests.test_reference_figures tests.test_readme_stop_buying` -- expected: OK.
- (loop) `git diff --quiet -- expected contract docs` -- expected: exit 0.
- (loop) Slot A, compile only: `iris_server_info` on `ocudocket-slot-a` (2026.1, web 52860). Then `iris_doc_load` and `iris_doc_compile` in `SC` for each changed or new class. Expected: clean.
- (loop) On a fresh `s122`, one class per call:
  - Snapshot 0;
  - `OcuDocket.Test.Flow.StopBuyingPlanTest`;
  - Snapshot 1;
  - `OcuDocket.Test.Flow.ConfirmTest`, `ExecutorTest`, `ListsReaderTest`, `OcuDocket.Test.Rules.ReadersTest`, `StopBuyingListTest`, `QuietStopBuyingTest`, `ShippingRulePlanTest`, `PressTest`;
  - then `OcuDocket.Test.Ops.AfterInstallTest`.

  Expected: each total equals its `Test` methods with 0 failed, `diff snap-0 snap-1` is empty, and AfterInstallTest passes in full.
- (loop) On `s122`: `OCD_TIER_STACK=s122 OCD_TIER_URL=<url from ci/stack.sh info --name s122> OCD_TIER_ROOT="$D" bash ci/tier3/stop-buying.test.sh > "$TMPDIR/sb3.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) Reversed, on a new fresh `s122`: `StopBuyingPlanTest`, then the tier 3 script, then `StopBuyingPlanTest` again, then `AfterInstallTest`. Expected: all pass. Then `bash ci/stack.sh down --name s122`.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) With `s122` down: `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo "rc=$?" >> "$TMPDIR/tier2.log"`. It runs about 21 minutes, so it is moved to the background: poll `tail -n 3` with short foreground calls until `rc=`. Expected: PASS with the counts of `bash ci/tier.sh 2 --list` (92 classes), and rc=0.
- (once) `bash ci/tier.sh 3 > "$TMPDIR/tier3.log" 2>&1; echo "rc=$?" >> "$TMPDIR/tier3.log"`. It runs about 51 minutes; poll the same way. Expected: PASS with 7 scripts, and rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.
- (once) `bash ci/stack.sh ls` -- expected: no stack of this worktree left.

**Shared surfaces:**
- The order-line reader map and statement: `test_readers`, `ListsSqlTest`, `ListsReaderTest`, `ReadersTest`, `agreement`, `fake_instance`, `test_remove_expired_stock`, `test_pack_first_list`.
- `purchase_order_lines`' keys: `test_engine_deliveries`.
- The stop rule: `test_stop_buying`, `StopBuyingListTest`.
- `Action.Writer`: every Approve and Confirm subclass inherits the default.
- `items` effect check: `test_items`, every kind's detect.
- The catalog's result key: `test_stop_buying_catalog`, `ci/catalogs.py`.
- Tier 2 and tier 3 lists: +1 class (StopBuyingPlanTest) and +1 script.
- The `stop-buying__all` record and the 172 supplied lines on a stack.
- `^OcuDocket.Test("writer")`.

The implement stage searches the test trees for each of these. Every test added or changed passes on a fresh environment, in either order.

**Mutations run (Rule 19):** each was applied to a scratch copy (a Python file copied back after the run, or a class loaded into `s122` from a scratch file and the original loaded again), the pinning test read red, and the tree was byte-identical after (`git status --short` and `git diff --stat` unchanged, md5 of the four mutated Python files unchanged).
- mutation: cancel sets `Active` instead of `Cancelled` (`kinds/stop_buying.py` `plan`) -> `test_stop_buying_plan` red (4 failures, both dates).
- mutation: defer moves the dates to the horizon itself (no added day) -> `test_stop_buying_plan` red (4 failures: the after value).
- mutation: `deliveries.on_order` ignores the line's own date (`"requested": order["requested"]`) -> `test_engine_deliveries` (1) and `test_stop_buying_plan` defer (2) red.
- mutation: the `Open` condition dropped from `_worked` -> `test_stop_buying` red: the PART005 and PART008 second-price test and the PartialShip-without-shipment-line test (3 failures).
- mutation: the executor's put-back of a set row skipped (`Executor.cls` `PutBackRow`, loaded into `s122`) -> `StopBuyingPlanTest` forced failure red (the call count, the lines as before, no line Cancelled).
- mutation: `Approve.cls` calls `CandidateWriter.RecordSettled` directly (loaded into `s122`) -> `StopBuyingPlanTest` settle failure red (record still open, error in the event log).
- mutation: `Confirm.cls` calls `CandidateWriter.RecordConfirmed` directly (loaded into `s122`) -> `ConfirmTest` confirm-write test red.
- mutation: the `EFFECT_VALUE` check removed (`if False:`) -> `test_items` red (4 failures).
- mutation: `cancel.result` reworded to "You cancelled {lines}." (a copy of the release tree) -> `stop-buying.test.sh` red at the answer check (the notice is not the story's string).
- mutation: the agreement reads a missing CSV header as `"x"` -> `test_agreement` red (13 failures).
- mutation: keep's early exit removed (`kinds/stop_buying.py` `plan`) -> `test_stop_buying_plan` keep test red (2 errors, both dates).
- mutation: an unknown option answers an empty plan instead of `ValueError` -> `test_stop_buying_plan` red (2 failures).
- mutation: an empty or absent line date no longer falls back to the order's (`deliveries.on_order`) -> `test_engine_deliveries` red (3 failures).
- mutation: the line's requested delivery date is not read (`deliveries.purchase_order_lines` gives None) -> `test_engine_deliveries` red (3 failures, the malformed-date row among them).
- mutation: the agreement fills a missing CSV header with the instance's cell (`row.get(name, other[name])`) -> `test_agreement` red (the filled-cell half).
- mutation: the agreement reads a missing header of any column as empty (`tables.OPTIONAL` ignored in `agreement._cells`) -> `test_agreement` `test_the_agreement_reads_only_an_optional_header_the_csv_row_lacks_as_an_empty_cell` red (5 failures: OrderId, ProductId, Quantity, Value, Status), run in code review cr-1. (`test_only_the_optional_headers_may_be_missing_from_the_csv_rows` stays green under it: with `OPTIONAL` emptied the `KeyError` comes from `tests/fake_instance.py` before `_cells` runs; it pins the fake instance and the `OPTIONAL` literal.)
- mutation: `cancel.result` reworded in `Text/StopBuying.cls` -> `test_stop_buying_catalog` red (2 failures).
- mutation: the `requestedDeliveryDate` entry dropped from `tables.COLUMNS` -> `test_readers` red.
- mutation: the effect-value bound measures only the money kind (`items._Check.figure`) -> `test_items` red (8 failures: the number and count forms, both groups and sides).
- mutation: `on_order` ignores the line's own date, loaded into a fresh `s122` -> `StopBuyingPlanTest.TestADeferAppliedInFullLeavesNoStoppableLineAsTheInstanceReadsItAndIsPutBack` red (the decision still holds after a defer).
- mutation: the plan's cancel drops its last row (a copy of the release tree) -> `stop-buying.test.sh` red at "lines" (171 canceled, not 172).
- mutation: the script's restore replaced by `true` (a copy of the release tree) -> `stop-buying.test.sh` red at "reset" (the record reads settled, 171 lines canceled).
- Not demonstrated: AC6 (task checks keep their rows). No single mutation of this story's code changes a task check's row; the pin is the `cmp` of the rows before and after the press in `stop-buying.test.sh`, which passes on 15 rows.

**Planned mutations (Rule 19), each reverted (`git status --short` and `git diff --stat` unchanged):**

| Mutation | Red test |
| --- | --- |
| Cancel sets `Active` | `test_stop_buying_plan` cancel |
| Defer date = the horizon | `test_stop_buying_plan` defer (after value) |
| `on_order` ignores the line's date | `test_engine_deliveries`, `test_stop_buying_plan` defer |
| Drop the `Open` condition | `test_stop_buying` DW-514 |
| Executor put-back skipped (in a stack copy) | `StopBuyingPlanTest` forced failure |
| `Approve.cls` line back to a direct `RecordSettled` call (stack copy) | `StopBuyingPlanTest` settle failure |
| `Confirm.cls` line back to a direct call (stack copy) | `ConfirmTest` confirm failure |
| Remove the `EFFECT_VALUE` check | `test_items` |
| `cancel.result` reworded (stack copy) | `stop-buying.test.sh` |
| Agreement reads a missing CSV header as `"x"` | `test_agreement` |

**QA (qa-1) - mutations re-run (Rule 19):** no test file was added (every AC already has a pinning test; see below). Each tier 1 mutation was applied to the tree in place and restored with `git checkout -- <file>`; the tier 3 and tier 2 mutations ran against a copy (a copy of the script, a copy of the release tree on stack `q122`), so the tree was never touched. After every one, `git status --short` and `git diff --stat` were empty.
- mutation: cancel sets `Active` (`kinds/stop_buying.py` `plan`) -> `test_stop_buying_plan` red (4 failures, both dates). AC1.
- mutation: defer moves only `requestedShipDate` (the delivery date left out) -> `test_stop_buying_plan` red (4 failures: the values and the after value). AC2.
- mutation: `deliveries.on_order` prefers the order's date (`order["requested"]`) -> `test_engine_deliveries` `test_a_line_with_its_own_requested_date_is_due_on_it...` and `test_stop_buying_plan` defer (in memory) red. AC2.
- mutation: keep's `If 'leaveAsIs {` becomes `If 1 {` in `Flow/Approve.cls` (copy of the release tree, stack `q122`) -> `StopBuyingPlanTest.TestAnApproveOfKeepIsAppliedChangesNoLineSettlesTheRecordAndWritesOneEntry` red (the Approve is not applied, the record is not settled) and the settle-failure test red; the plan, fault and defer tests stay green. AC3.
- fault injection: `UPDATE SC_Data.ProductInventory SET quantity = quantity + 1` on the README's next-expiring lot between the reconcile and the task checks (copy of `ci/tier3/stop-buying.test.sh`, own stack) -> the script is red at "task checks" only, naming the changed row ("10 units" to "11 units"); every other check passes, the restore puts the lot back. AC6. (Observation, not a defect of this story: the row's `mark` still reads `matches`, because the mark compares the lot uid, so the script's `cmp` of the rows before and after is what pins the unchanged value.)
- mutation: the `Open` condition dropped from `_worked` -> `test_stop_buying` red (3 failures: PART005 and PART008 at a second price, PartialShip without a shipment line). AC8.
- mutation: `items.EFFECT_VALUE = 17` -> `test_items` `test_an_effect_figure_written_in_sixteen_characters...` red. AC9.
- mutation: `Flow/Lists.cls` order-line literal without `requestedDeliveryDate` -> `test_lots_source.ListsSqlTest` red (2 failures). Review-patched surface (shared reader).
- mutation: `tables.OPTIONAL` widened to a third header (`Quantity`) -> `test_agreement.test_only_the_optional_headers_may_be_missing_from_the_csv_rows` red. Review-patched surface.
- mutation: `cancel.result` reworded to "You cancelled {lines}." -> `test_stop_buying_catalog` red (2 failures).
- Not re-run in qa-1 (already red in the implement stage and not changed since): AC4 (executor put-back skipped), AC5 (answer string and reset), AC7 (`Approve.cls` and `Confirm.cls` direct calls). Not demonstrable by a code mutation: the tier 3 stability poll (it guards a timing read; with the poll removed the script still passes).
- mutations_demonstrated=10 (AC1, AC2 twice, AC3, AC6, AC8, AC9, the cancel result text, and the reader literal and `OPTIONAL` of the review patches).

**Code review (cr-1) - mutations (Rule 19):** each Python mutation was applied in place from a scratchpad backup and restored with `cp`; `md5`, `git status --short` and `git diff --stat` were unchanged after each. The tier 2 runs were on a throwaway stack `r122` (fresh tree, attempt=1), taken down after.
- mutation: `agreement._cells` ignores `tables.OPTIONAL` (`mine = row.get(name, "")` for every column) -> `test_agreement` `test_the_agreement_reads_only_an_optional_header_the_csv_row_lacks_as_an_empty_cell` red (5 subtests).
- mutation: the `Open` condition dropped from `_worked` -> `test_stop_buying` `EdgeTest` red (3 failures: the second-price test's Friday subtests for PART005 and PART008, and the PartialShip test); the Monday subtests stay green under it, as the second price adds no other part's line on Monday either way. AC9.
- mutation: `stop-buying.effect.on-order` made 81 characters (`Text/StopBuying.cls`) -> `test_stop_buying_catalog` `test_the_effect_line_fits_the_press_records_budget_on_both_dates` red (and the contract example test). AC10, budget clause.
- mutation (AC6, recorded from QA qa-1's run): one lot's quantity +1 between the reconcile and the task checks -> `stop-buying.test.sh` red at "task checks". The pin is the `cmp` of the rows before and after the press; the `matches` marks stay `matches` under it.
- mutation: one line of the defer plan given its own requested delivery date before `StopBuyingPlanTest.TestADeferAppliedInFullLeavesNoStoppableLineAsTheInstanceReadsItAndIsPutBack` (on `r122`) -> red at "no line of the plan records a requested date of its own", and nothing applied (only that line held a date afterwards, its own).
- tier 2 after the patches (`Lines()` from `expected/`, the keep test's `absent` and plan-size asserts, the defer precondition): `StopBuyingPlanTest` 5/5 (107 asserts) on a fresh `r122`, snapshots before and after identical (`^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, uncompleted analyses 0, job key `sys`, 0 lines Cancelled or dated).
- measured on `r122`: setting and clearing a line's `requestedShipDate` and `requestedDeliveryDate` through the executor leaves its purchase order's dates and status unchanged, so the line rows are the whole before-state of a defer.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** `kinds/stop_buying.py` has `plan` (cancel sets `Cancelled`, defer moves both line dates to the first day after the horizon, keep gives no rows, an unknown option raises) and the `Open` order-status rule. `deliveries.on_order` reads a line's own requested delivery date, and both readers carry the two line date columns (`tables.OPTIONAL` names the headers the dataset files lack). `Approve` and `Confirm` call the candidate writer through a `Writer` parameter, with a failing `WriterFixture`. DW-485 (`EFFECT_VALUE`), DW-478 (Approve doc) and DW-514 (the two-price tests) are closed. The data API refuses a bare date for a line date, so defer writes `YYYY-MM-DDT00:00:00Z` (`2027-02-01T00:00:00Z`), recorded in Design Notes (i); the matrix's `2027-02-01` reads as that date.

**Files changed:** `python/ocudocket/kinds/stop_buying.py`, `python/ocudocket/engine/deliveries.py`, `python/ocudocket/items.py`, `python/ocudocket_io/tables.py`, `python/ocudocket_io/agreement.py`, `src/OcuDocket/Flow/Approve.cls`, `src/OcuDocket/Flow/Confirm.cls`, `src/OcuDocket/Flow/Lists.cls`, `src/OcuDocket/Text/StopBuying.cls`; new `src/OcuDocket/Test/Flow/WriterFixture.cls`, `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` (5 tests), `python/tests/test_stop_buying_plan.py`, `ci/tier3/stop-buying.test.sh`; changed tests `ConfirmTest.cls`, `fake_instance.py`, `test_agreement.py`, `test_engine_deliveries.py`, `test_items.py`, `test_readers.py`, `test_stop_buying.py`, `test_stop_buying_catalog.py`.

**Footprint extensions (report):** `python/ocudocket/items.py`, `python/ocudocket_io/agreement.py`, `python/ocudocket_io/tables.py`, `python/tests/fake_instance.py`, `python/tests/test_agreement.py`, `python/tests/test_engine_deliveries.py`, `python/tests/test_items.py`, `python/tests/test_readers.py`, `src/OcuDocket/Test/Flow/ConfirmTest.cls`, `src/OcuDocket/Test/Flow/WriterFixture.cls`, `ci/tier3/stop-buying.test.sh`, and, from the review, `.github/workflows/ci.yml` (the tier3 job's timeout and comment, 121 to 127) and `ci/tests/package-files.test.sh` (its term and a mutant).

**Review:** 34 findings from 4 layers. Patched: 10 medium rows (7 root causes: CI timeout term, `OPTIONAL` narrowing, defer readback test, tier 3 stability poll, effect bound for number and count) and 3 low. Rejected: 14 low and 7 false, each with its reason in the triage log. Deferred: none.

**Follow-up review recommended:** true. Unverified risk: the review patches (the `OPTIONAL` narrowing in the agreement and fake instance, the new defer readback tier 2 test, the tier 3 poll and the CI timeout term) were verified by the loop and tier runs but not re-reviewed by the layers. Patched at entry verdict: high 0, medium 7 root causes.

**Verification (final tree):** static checks (layers, signature, catalogs, steps, clock, static-checks) rc 0; tier 1 modules OK; `expected contract docs` unchanged; `ci/tests/python-unit.test.sh` 1101 tests PASS; slot A compile of the changed classes clean; fresh `s122` forward: snapshot 0 and 1 identical around `StopBuyingPlanTest` 5/5, `ConfirmTest` 24/24, `ExecutorTest` 22/22, `ListsReaderTest` 1/1, `ReadersTest` 1/1, `StopBuyingListTest` 3/3, `QuietStopBuyingTest` 3/3, `ShippingRulePlanTest` 7/7, `PressTest` 16/16, `AfterInstallTest` 15/15; reversed on a new `s122`: `StopBuyingPlanTest` 5/5, tier 3 script rc 0, `StopBuyingPlanTest` 5/5 with identical snapshots, `AfterInstallTest` 15/15; `ci/tier.sh 2` PASS (92 classes, 906 methods, 15 scripts, rc 0); `ci/tier.sh 3` PASS (11 classes, 74 methods, 7 scripts, rc 0, stop_buying_seconds 169); `ci/tests/[a-m]*` and `[n-z]*` no RED; no stack of this worktree left.

**Residual risks:** the handoff subagent's wide `iris_doc_load` glob uploaded this worktree's versions of 270 classes to slot A (12 refused for storage drops, `Action.cls` among them): slot A may hold them. `AfterInstallTest.TestAnAnalysisItemThatRunsAlreadyIsRestarted` failed once on an earlier stack under host load (analysis item did not start within 60 s) and passed in every later run, tier 2 included. The `Press` and `Approve` helpers in `StopBuyingPlanTest` copy `ShippingRulePlanTest`'s because their base class is an Epic 16 file. AC6 has no code mutation (see `## Verification`).
