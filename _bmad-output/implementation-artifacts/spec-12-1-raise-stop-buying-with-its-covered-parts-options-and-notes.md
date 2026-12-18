---
title: 'Story 12.1: Raise "stop buying" with its covered parts, options and notes'
type: 'feature'
created: '2026-12-08'
status: 'done'
baseline_revision: '738e8b3d8a62359ca90eb506585818f1e154668a'
baseline_commit: '738e8b3d8a62359ca90eb506585818f1e154668a'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-2 L117-136, AD-4 L149-160, AD-6 L173-183, AD-15 L323-335, AD-21 L414-424, AD-27 L492-506, AD-28 L508-517; Conventions rows "Items of step 2a" L548, "Press answer sentence" L549, "Catalogs" L553, "Expected answers" L560, "Declarations" L566 only)'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/key-decision.html (section 1 only: the wording of the opened decision)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-6-confirm-a-job-through-the-change-item.md (Verification "Setup" only: the fresh-tree and class-call recipes this spec reuses)'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Step 2a has no real decision kind yet. Sam cannot see that ten parts are already covered while 172 purchase order lines for them ($343,457.50) can still be stopped, so the guide's first item ("Stop buying parts that are already covered") does not exist.

**Approach:** Add the kind `stop-buying` as one plug-in module, one catalog class, one `CandidateKpiDeclaration` subclass, one expected file per as-of date, one README part and tests, following Epic 9's plug-in interface and Epic 10's test kind. The module takes the covered parts from the engine (`supply.supply`) and adds no engine function. It also makes `IssueKpiDeclaration.Check` refuse a cube with no `<listing>` (DW-424). This story raises the decision only: `plan` is Story 12.2's.

## Boundaries & Constraints

**Always:**
- Covered parts, what is on order and its value come only from `ocudocket.engine.supply.supply` at the context's minimum days (setting `minimum-days`, default 21) and `deliveries` (AD-4). The kind adds no function to `python/ocudocket/engine/**`.
- A line can still be stopped when it is on order for a covered part within the horizon (the engine's window, DW-283), nothing on its purchase order has shipped (no supply shipment line ships any line of that order), and its order's requested ship date (`RequestShipDate`) is after the as-of date.
- Figures, deadline and money at risk are computed by the module, never written in it. Tests, the README check and the cross-route check read the figures only from `expected/` (AD-21).
- The candidate is one item of `python/ocudocket/items.py`'s interface, with uid `stop-buying__all`. No text in a stored part (spine row "Items of step 2a", U-81): part and supplier names appear only in row cells.
- Every sentence is a catalog key of `stop-buying` (AD-15). The wording follows `key-decision.html` section 1 and FR-14. The issue KPI's label and description are at most 128 characters, and the analysis text at most 512.
- Constant SQL text only (U-130). The press deadline, `Budget`, `Client.Timeout` and the executor stay unchanged.

**Never:**
- Edit `src/OcuDocket/Flow/Lists.cls`, the `SC_Data.Product` entry of `python/ocudocket_io/tables.py`, `_Check.rows` in `items.py`, any existing `python/ocudocket/engine/**` or `contract/**` file, or any contended path. Add nothing to `contract/`, `OcuDocket.Api` or `web/` (AD-28).
- Write a `plan`, plan rows, or anything of Story 12.2 or 12.4. No option suggests a substitute part. No README or bonus text claims BI.
- Run tier 2 or tier 3 on a dev slot. Slot A (`ocudocket-slot-a`, namespace `SC`) is for load and compile only.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Supplied, Dec 11 | CSV tables, `asOf` 2026-12-11, horizon 2027-01-31, minimum days 21 | One candidate `stop-buying__all`. The figures equal `expected/supplied/2026-12-11/stop-buying.json` (172 lines, 48,640 units, $343,457.50, deadline 2026-12-13, $72,437.00 left), plus the engine file's covered on-order figures | none |
| Supplied, Dec 14 (Monday) | Same, `asOf` 2026-12-14 | Equals `expected/supplied/2026-12-14/stop-buying.json` (166 lines, 46,640 units, $329,175.00, $86,719.50 left) | none |
| Order part-shipped | A covered part's line whose order has any shipment line | Not stoppable; still counts in value on order | none |
| Requested ship date not after as-of | Order `RequestShipDate` on or before `asOf` | Not stoppable | none |
| Nothing stoppable | No covered part, or no stoppable line | `detect` returns `[]`, so an open record is withdrawn (AD-27) | none |
| Line outside the horizon | A covered part's line requested after the horizon | Not on order and not stoppable (DW-283) | none |
| Cancelled line | Line status `Cancelled` | Not on order (`deliveries.on_order`) | none |
| DW-424 | A loaded issue KPI declaration whose cube has no `<listing>` | `Check` answers an error naming the class and the cube, and `Apply` defines no KPI | Status error, nothing written |

</intent-contract>

## Code Map

- `python/ocudocket/plugins.py` -- the contract: `STEP` literal, `KIND`, `detect(tables, context, readings)`, optional `figures(tables, context)` (L130). `detect` passes each kinds candidate through `items.fields` (L222-240).
- `python/ocudocket/items.py` -- item interface (L1-50). The helpers `money`, `count`, `date`, `text` and `number`. Decision keys `deadline`, `moneyAtRisk`, `options` (exactly one `recommended`; labels `cautious` and `leave-as-is`), facts with `notes`, and rows (total first, `changedBy` option ids, `main` cell equals `moneyAtRisk`).
- `python/ocudocket/engine/supply.py:150-193` `supply(tables, as_of, horizon, minimum_days)` gives `covered` and `coveredOnOrder` (212, 57,611, $415,894.50), plus `parts[p].days[d].stock`. Reuse `_on_order_in_window`'s rule through `supply._arrival_day` only as the engine applies it. Recompute the per-line list from `deliveries.on_order` filtered by `_arrival_day`, exactly as `supply` does (L156-158).
- `python/ocudocket/engine/deliveries.py` -- `supply_shipments` (lines carry `orderLine`), `purchase_orders`, `purchase_order_lines`, `on_order` (L107-125; a line takes its order's requested delivery date). `stock.unit_prices` and `value_of` value the lines (equal to the line `Value` on this data).
- `python/ocudocket_io/tables.py:14-43` `COLUMNS` -- `SC_Data.PurchaseOrder` has only `uid`, `orderStatus` and `requestedDeliveryDate` today. There is no `supplierId` and no `requestedShipDate` (see Clarification 1). `SC_Data.Product` is read whole, under the instance's column names (`name`), until Epic 14's entry `{"uid": "ID", "name": "Name", "productCategory": "Category"}` merges (commit 525ba1d2 on `OCD-epic14`). `SC_Data.Supplier` gives `Name`.
- `src/OcuDocket/Flow/Lists.cls:310-360` `TableRows` -- the rows path's constant statement per table (PurchaseOrder at L329-330). It is pinned equal to `tables._statement` by `python/tests/test_lots_source.py` `ListsSqlTest` (L153-195) and `src/OcuDocket/Test/Flow/ListsReaderTest.cls` (AD-21). Epic 14's file: read only.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- Epic 10's test kind `zz-test-decision`. `XData CatalogSource` (L48-93, the catalog keys), `DeclarationSource` (L99-106, `Step` and `KindId` only), `XData DecisionItem` (L151-297, an item with fact notes, option effect and notes, rows with `changedBy`), `DecisionPlugin` (L367-421), and `LoadHeads`, `Attach` (L781), `Plant`. These are the siblings to follow.
- `src/OcuDocket/Ops/CandidateKpiDeclaration.cls` -- the doc (L1-17) lists every catalog key a kind supplies. `IssueKpiDeclaration.cls`: `KpiNameOf` (L39, gives `OcuStopBuying`), `CubeNameOf` (L51), `Check` (L81-85, the DW-424 spot, after the no-cube refusal), `NoCubeMessage` (L36). `KpiDeclaration.Check` (L114-125) shows the `%DeepSee.Utils` use. `%DeepSee.Utils.%GetCubeListings(cube, .listings)` leaves `listings` undefined when the cube has none.
- `src/OcuDocket/Product/Cubes.cls:42` -- the generated head cube's `Heads` listing (`OcuCandidateHeads` passes DW-424). The BI cubes (for example `OcuDocket.BI.OnTime`) have no listing.
- `src/OcuDocket/Text/StormWarning.cls` -- the kind catalog sibling (`Prefix`, `Step`, `XData Entries`, `"allow": ["issue"]`). `ci/catalogs.py check` (L191-245): key forms, no `!`, no clock time, US spelling ("canceled"), "issue" only with `allow`, no literal non-ASCII.
- `src/OcuDocket/Flow/Shape.cls` -- `SetTiming` (L643), `ItemFactsOf` (L655), `OptionsOf` (L680-707, `.reason` for the recommended option, `AsksFirst` against `large-amount`, L885-892), `EffectLinesOf` (L711), `DecisionRowOf` (L469-487, `.short`), `RecordTexts` (L529-548), `ResultSentence` (L363). Read only.
- `ci/steps.py:160-192` -- pairing: exactly one concrete class extending `OcuDocket.Ops.CandidateKpiDeclaration` directly, with `Parameter KindId = "stop-buying";` and `Parameter Step = "2a";`.
- `python/ocudocket_io/expected.py` -- `read` (L78), `check` (L122, plug-in figures compare exactly), `compare_steps` (L150). The file shape is `{"figures": {...}}` with integers or strings.
- `python/tests/test_reference_figures.py` -- `EXAMPLES` (L163-196) and `test_no_source_file_states_a_figure_of_the_expected_files_outside_the_examples` (L373). It watches only the engine owners (L217-227). Tier 1 sibling patterns: `test_expected.py` (L412-421 for both dates), `test_storm_warning.py` `ScanTest` (L309), `test_storm_warning_catalog.py`.
- `ci/readme.py` -- markers `<!-- expected: <dataset>/<as-of>/<owner>/<figure> -->` and `<!-- definition: <owner> <key> -->` (L34-36). A marker whose step is not in `release/steps` is skipped. `python/tests/test_readme_humidity.py:181` and `test_readme_on_time.py` (L74-77) un-skip in a temp copy.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls:29-46` -- pins the as-of folder's file list (L43). A new expected file must be named there.
- `src/OcuDocket/Test/Flow/IssueKpiTest.cls:162-189` -- `TestEveryIssueKpiLabelAndDescriptionFitAProductField` loops over `Subclasses.Loaded("OcuDocket.Ops.IssueKpiDeclaration")`. This is the DW-424 sibling. `CandidateKpiTest.cls:71` is the candidate-kind form.
- `src/OcuDocket/Test/Api/DecisionsAreaTest.cls:25-32` -- `Api.Decisions.List()` and the `Served()` helper. `ci/tier2/decisions.test.sh` uses `CandidateKpiFixture.LoadHeads`, `ListsCase.ListNow` and `Bridge.RecordFeatures`. `Ops/Figures.cls:41-65` reads `expected/` through `Rules.Bridge` (`ocudocket_io.expected:read`).
- `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/key-decision.html` section 1 -- the wording: the facts, the two notes beside the first fact, each option's name, effect and note, the reason, and the leave-as-is note. The `contract/decisions.json` example (L177-290) gives the served shape.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/kinds/stop_buying.py` -- `KIND = "stop-buying"`, `STEP = "2a"`, `detect(tables, context, readings)` and `figures(tables, context)` (the names under Design Notes "Figures"). Work `supply.supply(tables, asOf, horizon, minimum days)`. The stoppable lines are the engine's in-window `on_order` lines of covered parts whose order has no shipment line and has `RequestShipDate` after `asOf`. Return one item, or `[]` when none is stoppable:
  - `deadline`: the earliest such `RequestShipDate`.
  - `moneyAtRisk`: their value (`stock.value_of`).
  - Facts: on order for covered parts (count of parts, lines, units, figure money $415,894.50, notes forecast and expiry), and the stoppable lines (lines, units, value).
  - Options:
    - `cancel` (1, `recommended`, amount, effect `stop-buying.effect.on-order` before 415,894.50 and after 72,437.00, note `cancel`, reason params);
    - `defer` (2, `cautious`, the same amount and effect, note `defer`, the horizon date);
    - `keep` (3, `leave-as-is`, amount `None`, no effect, note `keep`).
  - Rows: Part, Supplier, Requested ship date, Requested delivery date, Units and Value (main). The total row comes first (lines count, units, value). Each line row has `changedBy ["cancel","defer"]`, uses plain names from `SC_Data.Product.Name` and `SC_Data.Supplier.Name`, and is sorted by requested ship date, then part, then line uid.
  - Rationale: FR-14 (AD-4, AD-28).
- `src/OcuDocket/Text/StopBuying.cls` -- the catalog, with `Prefix = "stop-buying"` and `Step = "2a"`:
  - `issue.name`, `.counted` and `.text`, with `allow ["issue"]` where needed;
  - `decision.title` ("Stop buying parts that are already covered"), `rows.label` ("See the lines"), `rows.hide`;
  - per option `.name`, `.agree`, `.progress` and `.record`; for `cancel` also `.short` ("Cancel {lines} purchase order lines", which renders "Cancel 172 purchase order lines") and `.reason`, computed with its params (mockup);
  - every fact, note, effect and column key, and the unit words `.one` and `.many`.
  - No `.option.<id>.result`: Story 12.2 owns the result wording.
- `src/OcuDocket/Ops/StopBuyingKpi.cls` -- extends `OcuDocket.Ops.CandidateKpiDeclaration` with only `Parameter Step = "2a";` and `Parameter KindId = "stop-buying";`, following `CandidateKpiFixture` `DeclarationSource`.
- `src/OcuDocket/Ops/IssueKpiDeclaration.cls` -- DW-424: add `Parameter NoListingMessage` and, in `Check` after the no-cube refusal, refuse when `%DeepSee.Utils.%GetCubeListings(..CubeNameOf(), .listings)` fails or leaves `listings` undefined. Update the doc. This is a footprint extension, owned by DW-424.
- `expected/supplied/2026-12-11/stop-buying.json`, `expected/supplied/2026-12-14/stop-buying.json` -- the figures the kind owns (Design Notes "Figures").
- `docs/readme/37-stop-buying.md` -- plain words from FR-14 and PRD addendum section 2.3: the decision, the rule, and the figures on both dates, each number behind an `expected:` marker (for example `supplied/2026-12-11/stop-buying/stop-buying.stoppable.value`), plus `definition:` markers for the rule text if the catalog holds it. No `ci-run` block, and no BI text.
- `python/tests/test_stop_buying.py` -- tier 1, over the CSV tables for both dates:
  - the scan finds `stop-buying` at step 2a only;
  - one candidate, `stop-buying__all`;
  - every figure equals the expected file (`expected.read`), and the engine file's `supply.covered.on-order.*` and `decision-order.stop-buying.deadline` and `.money-at-risk` agree with the item;
  - the options, labels, amounts and effect, and exactly one recommended;
  - the notes sit beside the first fact and on cancel, defer and keep;
  - the rows: the total row first, the rows add up to `moneyAtRisk`, 172 line rows each `changedBy` cancel and defer, and plain names;
  - every I/O matrix edge on small made-up tables (a part-shipped order, a ship date on the as-of date, nothing stoppable gives `[]`, a line after the horizon, a cancelled line);
  - the uid fits, and `items.fields` accepts the item.
  - Read figures only from `expected/`.
- `python/tests/test_stop_buying_catalog.py` -- following `test_storm_warning_catalog.py`: every key the item names is in the catalog, the issue texts are at most 128 and 512 characters rendered, no text mentions "substitute" or "alternate", and the title and short form are word for word.
- `python/tests/test_reference_figures.py` -- watch the `stop-buying` owner's figures in `stated_figures`, and add `EXAMPLES` only where needed. This is a footprint extension.
- `python/tests/test_readme_stop_buying.py` -- following `test_readme_humidity.py`: copy the tree with `release/steps` set to `0\n1\n2a\n`, and `ci/readme.py check` passes with 0 skipped and the exact marker count.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- add `stop-buying.json` to the pinned file list (L43). This is a footprint extension.
- `src/OcuDocket/Test/Flow/IssueKpiTest.cls` -- DW-424, tier 2:
  - (a) every loaded issue KPI declaration's cube has a listing, and its `Check` is OK;
  - (b) forcing: a `ClassFixture`-compiled test declaration whose `CubeNameOf` answers a loaded BI cube with no listing makes `Check` answer the `NoListingMessage` error. Remove it in teardown.
  - This is a footprint extension.
- `src/OcuDocket/Test/Flow/StopBuyingListTest.cls` -- tier 2 cross-route check, STACK ONLY:
  - Bring the stack to step 2a (`CandidateKpiFixture.LoadHeads` with the dataset loaded, then `ListsCase.ListNow`).
  - Read `Api.Decisions.List()` and the one decision through the area.
  - Assert: `stop-buying__all` is first under `this-week`, and its money at risk, deadline, facts' figures and options' amounts and effects equal `expected/supplied/<asOf>/stop-buying.json` and the engine file, read through `Rules.Bridge` (`ocudocket_io.expected:read`). Its rows add up to the money at risk.
  - Put back the steps, the records and the install record.

**Acceptance Criteria:**
- Given the supplied dataset as of December 11, 2026, when `detect` runs, then it returns one candidate `stop-buying__all` from the engine's covered parts, with no engine function added, and a line is stoppable only when nothing on its order has shipped and its requested ship date is after the as-of date.
- Given that candidate (tier 1), when its facts are read, then they state the ten covered parts, 212 lines and $415,894.50 on order, and 172 lines, 48,640 units and $343,457.50 that can still be stopped. The title is "Stop buying parts that are already covered", the deadline is 2026-12-13 (served as "Sunday, December 13"), and the money at risk is $343,457.50. Every figure is read from `expected/`.
- Given its options, when they are read, then they are `cancel` (recommended, with the reason computed from its numbers), `defer` (cautious, to the first day after the horizon) and `keep` (leave as is, no amount). Cancel and defer carry $343,457.50, so both ask first, and each states value on order for covered parts $415,894.50 → $72,437.00. The short form is "Cancel 172 purchase order lines".
- Given its notes, when they are read, then the forecast note and the expiry note stand beside the first fact, the cancel note on cancel and the defer note on defer, and no text suggests a substitute part.
- Given its rows, when they are read, then the total row comes first and equals $343,457.50, and 172 line rows follow with part, supplier and dates in plain names, each `changedBy` cancel and defer.
- Given the Monday date, when tier 1 runs as of December 14, then the figures are 166 lines, 46,640 units, $329,175.00 and $86,719.50 left, from `expected/`.
- Given a fresh install with step 2a on, when the tier 2 cross-route check reads the decision list, then "stop buying" is first under "This week" with the figures above, read only from `expected/`.
- Given `docs/readme/37-stop-buying.md`, when the README check runs with step 2a in `release/steps`, then every figure equals `expected/` and none is skipped.
- Given a loaded issue KPI whose cube has no `<listing>`, when the installer applies it, then `Check` refuses it, and every loaded issue KPI's cube has a listing (DW-424, tier 2).

### Review Findings

Code review 1 (2026-12-09, full-opus tier: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor): 51 raw findings, 27 rejected, 24 grouped into 15 entries (high 0, medium 4, low 11). Fields: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] A. Helpers copied instead of reused (Rule 2, AD-4): `_day` repeats `engine.sales._date_part`, `_money` repeats `items.money`, and `_worked` rebuilds `supply._on_order_in_window` inline; nothing pins the kind's on-order list to the engine's `coveredOnOrder` [python/ocudocket/kinds/stop_buying.py:70,99,113] -- medium | low (calls of existing functions, tier 1 pins) | in-story | clear (blind-hunter+acceptance-auditor+reviewer) -- fixed: `_ship_day` calls `sales._date_part`, `_money` calls `items.money`, the window is `supply._on_order_in_window`; new pin `test_the_lines_on_order_are_the_engines_covered_lines_on_order` (lines, units, value equal `coveredOnOrder`, both dates).
- [x] [Review][Patch] B. AC 5 supplier and requested-delivery-date cells are never checked: a supplier cell holding the part's name, or the ship date in the delivery column, passes every test [python/tests/test_stop_buying.py:156] -- medium | low (tier 1 assertion) | in-story | clear (verification-gap) -- fixed: the rows test compares whole rows, with the supplier name and the requested delivery date read independently from `SC_Data.PurchaseOrder` and `SC_Data.Supplier`.
- [x] [Review][Patch] C. AC 7 "first under This week" cannot fail on order: the class records only `stop-buying` as a feature, so the served list holds one decision; the shipping rule decision the same recompute raises is never listed beside it [src/OcuDocket/Test/Flow/StopBuyingListTest.cls:82] -- medium | med (tier 2, stack-verified) | in-story | clear (blind-hunter+verification-gap+acceptance-auditor) -- fixed: the class records both step 2a decision kinds as features, lists the shipping rule's record too (`Raise`), and asserts This week holds `decision-order.step-2a.1` then `.2` of the engine file; 3 of 3 green on stack `cr121`.
- [x] [Review][Patch] D. Shared surface left in its old shape (Rule 19): `ShippingRuleCase.Clean` deletes only its own kind's record, so `ShippingRuleTest` (and `ShippingRulePlanTest`) now leave an open `stop-buying__all`, and `StopBuyingListTest` leaves an open `shipping-rule__all`, on the stack [src/OcuDocket/Test/Api/ShippingRuleCase.cls:112] -- medium | low (test base, stack-verified) | in-story (footprint extension, `src/OcuDocket/Test/**`) | clear (blind-hunter+edge-case-hunter) -- fixed: `ShippingRuleCase.Clean` removes the records of both real step 2a decisions (`RealUids`) and clears both KPIs' issues; `StopBuyingListTest`'s own Clean override dropped; `ShippingRuleTest` 6 of 6 and `StopBuyingListTest` 3 of 3 green on `cr121`, no `stop-buying__all` or `shipping-rule__all` record left after either.
- [x] [Review][Patch] E. `_names` doc describes the pre-Epic-14 reader (product table read whole under `uid`/`name`); both readers give `ID`/`Name`, so the fallback branch is dead (the earlier triage's "live" reason no longer holds) [python/ocudocket/kinds/stop_buying.py:88] -- low | low | in-story | clear (blind-hunter+verification-gap+acceptance-auditor) -- fixed: `_names` reads `ID`/`Name` only, doc corrected.
- [x] [Review][Patch] F. `_orders` reads `SupplierId`/`RequestShipDate` with `.get`: a reader without the column makes nothing stoppable and withdraws the decision for good (AD-27) instead of failing loudly as the engine's readers do [python/ocudocket/kinds/stop_buying.py:85] -- low | low | in-story | clear (blind-hunter) -- fixed: `_orders` reads `row["SupplierId"]` and `row["RequestShipDate"]`; new edge test `test_a_purchase_order_table_without_the_ship_date_column_fails_and_withdraws_nothing`.
- [x] [Review][Patch] G. `issue.text` says stopping the lines "keeps stock that would expire from arriving", which the kind does not show and FR-14's expiry note contradicts [src/OcuDocket/Text/StopBuying.cls:21] -- low | low | in-story | clear (blind-hunter) -- fixed: "keeps stock that is not needed through the horizon from arriving" (the engine's covered rule).
- [x] [Review][Patch] H1. Wording departs from `key-decision.html` section 1: the first fact drops "that are", cancel reads "Cancel the 172 purchase order lines" (mockup "Cancel the 172 lines") and defer "Defer 172 purchase order lines past ..." (mockup "Defer the 172 lines until after ...") [src/OcuDocket/Text/StopBuying.cls:25,32,38] -- low | low | in-story | clear (acceptance-auditor) -- fixed: "On order for {parts} that are already covered through ...", "Cancel the {linesShort}", "Defer the {linesShort} until after {horizon}" (new param `linesShort`, unit keys `stop-buying.short-line.one`/`.many`; the defer name renders 56 characters, within 64).
- [x] [Review][Patch] H2. AC 3 "defer ... to after the horizon": no test renders the defer option's name or checks it states the horizon [python/tests/test_stop_buying_catalog.py] -- low | low | in-story | clear (verification-gap) -- fixed: new `test_cancel_and_defer_name_the_lines_and_defer_names_the_horizon_it_moves_them_past`.
- [x] [Review][Patch] I. Tests pin non-Fixed catalog wording word for word (Conventions row "Catalogs"): the two notes (tier 1 and tier 2), the effect name and the six column headings (tier 2) [python/tests/test_stop_buying_catalog.py:184, src/OcuDocket/Test/Flow/StopBuyingListTest.cls:106,122,141] -- low | low | in-story | clear (acceptance-auditor) -- fixed: tier 1 checks the notes by their phrases; tier 2 compares the notes, the effect's name and the columns with `Text.Renderer` (`StopBuyingListTest.Text`). The title, short form and "See the lines" stay word for word: the AC and the spec's Tasks quote them.
- [x] [Review][Patch] J. README rule says a line "requested after the horizon" right after defining the rule by the ship date; the horizon test is the order's requested delivery date [docs/readme/37-stop-buying.md:7] -- low | low | in-story | clear (blind-hunter) -- fixed: "or whose order's requested delivery date is after the horizon".
- [x] [Review][Patch] K. The covered-parts cross-check compares two expected files and no code: it cannot fail on any change of the module [python/tests/test_stop_buying.py:110] -- low | low | in-story | clear (verification-gap) -- fixed: the Friday check compares the module's covered set with the engine file's `supply.covered.parts`.
- [x] [Review][Defer] L. `CandidateKpiFixture.QuietKinds` names one real kind in a shared fixture (and the fixture edits were not on the planned footprint list) [src/OcuDocket/Test/Product/CandidateKpiFixture.cls:822] -- deferred: low | med | in-epic | clear; wontfix-accepted, follows the `HeldMinimum` precedent that quiets the shipping rule; DW-496 (acceptance-auditor). Footprint extensions of this story, reported: `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`, `src/OcuDocket/Test/Product/IssueKpiFixture.cls`, `python/tests/test_readers.py` (implement), `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (this review, D)
- [x] [Review][Defer] M. `contract/decisions.json`'s served `stop-buying__all` examples no longer match the served item (notes, second fact, option names) [contract/decisions.json] -- deferred: low | low | out-of-footprint (AD-28: a kind adds nothing to `contract/`) | clear; wontfix-accepted, DW-497 (blind-hunter)
- [x] [Review][Defer] N. `{parts}` counts every covered part, also one with nothing on order, while the first fact reads as the parts on order [python/ocudocket/kinds/stop_buying.py:154] -- deferred: low | low | in-story | spec-bound; wontfix-theoretical, all 10 covered parts have lines on order on both dates; DW-498 (blind-hunter)

Rejected (27):
- BH5 `37-` prefix shared with `37-remove-expired-stock.md`: low; the fix renames the file the AC names (spec edit).
- BH8 forcing test rests on a BI cube with no listing and checks Apply only as refused: low; both fail loudly, and the Check refusal is pinned by its mutation.
- EC1 `PartialShip` order with no shipment line: false; the spec's stop rule is "no supply shipment line ships any line of that order".
- EC2 a shipment line of a shipment not yet shipped: false; same rule, and `deliveries.on_order` counts every shipment line, delivered or not.
- EC3 ship date after the horizon with the delivery date inside it: low; needs a ship date after the delivery date, and the fix adds a guard.
- EC4 fractional units, rows and total: low; rejected before (wontfix-theoretical), both dates add up exactly.
- EC5 `after` rounded once from exact values: low; supplied line values are whole cents and both dates compare exactly.
- EC6 empty `SupplierId` gives a blank cell: low; every supplied order has a supplier, and a blank cell states no false name.
- EC7 reason says the stock is expiring whatever the data: false; mockup wording the spec binds.
- EC8 a `%GetCubeListings` error reads as "no listing": false; the spec says to refuse when it fails.
- EC9 listing refusal before KpiDeclaration's other refusals: low; the spec places it after the no-cube refusal, and both refuse.
- EC10 `ClassFixture.Create` failure errors the method: low; it fails loudly.
- EC11 hard-coded `OcuHumidPeriodHeads`: low; rejected before, fails loudly.
- EC12 a regression that lets Apply define the test KPI leaves it: low; only on a regression the test already reports.
- EC13 every BI cube gains a listing: low; fails loudly.
- EC15 `Kpis.Get` failing with another code: low; mirrors `ShippingRuleCase`, no reachable case shown.
- EC16 no expected file gives INVALID OREF: low; fails loudly.
- EC17 an empty This week gives INVALID OREF: low; fails loudly (the C patch checks the size first).
- EC18 / AA7 the served deadline text and the README's deadline days are not behind a marker: low; rejected before, AC 2 quotes the served text and `test_the_deadline_days_the_part_states_are_the_deadlines_of_the_kinds_files` reads them from `expected/`.
- EC19 `QuietKinds` deletes an existing real record: low; rejected before, a throwaway stack holds none.
- EC20 dropped `[0]` lets a missing step 2a engine file pass: false; `test_stop_buying.figures_of` asserts exactly one engine file for each date.
- EC21 commit message omits the AfterInstallTest red: low; the spec's Auto Run Result states it, commits are not rewritten.
- VG4 "both ask first" has no own mutation: false; `asksFirst` is Shape's rule over the amount, and AC 3 has its mutation.
- VG8 test (a) runs at steps 0 and 1 only: low; every candidate KPI reads the one generated `OcuCandidateHeads` cube with its listing, Apply's Check refuses otherwise, and `CandidateKpiTest` asserts the product holds each loaded candidate KPI.
- VG9 forcing test needs install state it did not create: low; fails loudly.
- AA8 `test_readers.py` and `EXAMPLES` not on the planned list: false; the first is the COLUMNS pin the grant changes, the second is allowed by the spec ("add `EXAMPLES` only where needed"). Both are reported as footprint extensions.
- AA5 sub-claim (entry E kept the rest) a uid shown when a name is missing: low; the supplied data names every part and supplier, and the module doc states the fallback.

## Spec Change Log

- 2026-12-08 (lead): the three Clarification Needed items ruled by the orchestrator as recommended; status set to ready-for-dev with no re-plan; implement waits for Epic 14's merge and an integrate-forward.

## Review Triage Log

### 2026-12-08 -- Review pass
- verdicts: 36 findings -- high 0, medium 3, low 33, false 0, maybe-false 0 (3 medium and 8 low patched; the rest rejected as spec-bound, by-design, descriptive or not worth the fix)
- findings:
  - Blind Hunter
    - `[low]` `[reject]` private `supply._arrival_day` used to rebuild the window -- the spec's Code Map names exactly this use and forbids an engine function; a test pins the window edge (line after the horizon).
    - `[medium]` `[patch]` `_minimum`, `_whole`, `_names` resemble `shipping_rule.py` helpers (Rule 2) -- the contended `shipping_rule*` cannot be edited to share them; reason recorded under Design Notes "Extend, don't copy". The missing-setting difference (default here) is the spec's "setting `minimum-days`, default 21".
    - `[low]` `[patch]` no test ships a different line of the same order -- added `test_a_shipment_line_of_another_line_of_the_order_...`; mutation recorded.
    - `[low]` `[patch]` row tie-break (part, line uid) unpinned -- the rows test now compares the whole order against an independent sort; mutation recorded.
    - `[low]` `[patch]` `len("stop-buying__all") == 16` is vacuous -- replaced by an assertion on the item's subject; the live uid bound stays in the scan test. The other two remarks (an optional `if` guard, an unused variable) are not defects: the Monday engine file holds no `supply.covered.parts` and the kind's own file pins 10 parts.
    - `[low]` `[reject]` the list test hard-codes "Sunday, December 13" -- the AC states the served text; the figure itself is read from `expected/`.
    - `[low]` `[reject]` catalog says "seasonal", "already expiring" -- word for word from `key-decision.html` section 1, which the spec binds the wording to; the forecast and expiry notes qualify it (by-design).
    - `[low]` `[reject]` README omits the no-ship-date and clamp rules -- the README states the decision and its figures in plain words; the rule detail is pinned by tier 1.
    - `[low]` `[reject]` `Check` reads any `%GetCubeListings` error as "no listing" -- the spec says to refuse when it fails or leaves `listings` undefined; the message names the class and cube.
    - `[low]` `[reject]` `QuietKinds` fixture robustness (hard-coded deadline, leftover on a dead run) -- test-only; `UnloadHeads` removes the record on every normal run, and the deadline in a withdrawn record is never read.
    - `[low]` `[reject]` spec still shows `Status: blocked` under Auto Run Result -- rewritten at finalize.
  - Edge Case Hunter
    - `[medium]` `[patch]` one malformed ship date on an unrelated order blocked the whole decision -- `_orders` keeps the recorded text and `_worked` reads the date only for orders with a covered line on order; test and mutation added.
    - `[low]` `[reject]` `PartialShip` status with no shipment line offered as stoppable -- the spec's stop rule is "no supply shipment line ships any line of that order", not the status.
    - `[low]` `[reject]` guard that raises when the on-order lines disagree with the engine -- adds a branch for a state the pinned window test already covers; no reachable failure shown.
    - `[low]` `[reject]` rows may differ from the total by a cent with fractional-cent prices -- `wontfix-theoretical`: line values equal the order lines' recorded values on this data, and both dates are pinned; would become real with a dataset priced in fractions of a cent.
    - `[low]` `[reject]` `IssueKpiTest` names `OcuHumidPeriodHeads` for the cube with a listing -- the class is shipped in this tree and the preceding test proves its listing; a wrong name would fail loudly.
    - `[low]` `[reject]` cube-not-built error reads "no listing" -- same as the Blind Hunter row on `Check`.
    - `[low]` `[reject]` `QuietKinds` deletes an existing record -- a fixture that runs on a throwaway stack with its own data; no shared record exists there.
    - `[low]` `[reject]` catalog asserts "seasonal" and "expiring" as fixed prose -- by-design (mockup wording), see above.
    - `[low]` `[reject]` claim: reason is "computed with its params" -- the spec's wording; the figures in it are computed, the phrases are the mockup's.
    - `[low]` `[reject]` claim: list test never calls `LoadHeads` -- intended: it must not meet the quiet record (recorded under "Ruled in-stage").
    - `[low]` `[reject]` claim: rows add up on the supplied data only -- same as the rounding row.
  - Verification Gap
    - `[medium]` `[patch]` `minimum-days` ignored by every test -- added a run at 60 days (137 stoppable lines) checked against `supply.supply` at 60; mutation recorded.
    - `[low]` `[patch]` row order after the ship date unpinned -- same patch as above.
    - `[low]` `[patch]` vacuous `len(...) == 16` -- same patch as above.
    - `[low]` `[patch]` no `mutation:` line for AC 2 to 6 -- eight mutations applied, observed red, reverted (byte-identical) and recorded under Verification.
    - `[low]` `[reject]` Monday skips the covered-parts cross-check -- the Monday engine file holds no such figure; the kind's file pins 10.
    - `[low]` `[reject]` `_names` fallback "dead" -- live: the CSV reader gives `ID` and `Name`, the tables reader `uid` and `name`.
    - `[low]` `[patch]` `_orders` parses every order -- same patch as the Edge Case Hunter row.
    - `[low]` `[reject]` `ISERR` arm of `Check` untested -- the spec names the refusal for a cube without a listing; the unbuilt-cube arm is defensive.
    - `[low]` `[reject]` IRIS tests not run by the reviewer -- the stage ran them on `s121`; the full suite runs once before finalize.
  - Intent Alignment (descriptive, no defect named)
    - `[low]` `[reject]` KPI limits pinned on catalog keys, not the stored KPI -- the stored KPI is checked for every issue KPI by `TestEveryIssueKpiLabelAndDescriptionFitAProductField`.
    - `[low]` `[reject]` Monday has no IRIS check -- the spec's tier 2 AC is the Friday as-of; Monday is tier 1.
    - `[low]` `[reject]` `Check` change is global -- the spec's DW-424 intent.
    - `[low]` `[reject]` fixture side effect outside the intent text -- ruled in-stage and recorded.
    - `[low]` `[reject]` private engine helper -- see the first row.

## Design Notes

**Orchestrator rulings (2026-12-08, logged at feature 7ca32441, category decide), on "Clarification Needed" 1 to 3 below, all as recommended:**
1. Purchase order columns: granted once Epic 14 merges. One change in both readers, `python/ocudocket_io/tables.py` `COLUMNS` and the `Flow/Lists.cls` `TableRows` literal: add `requestedShipDate` and `supplierId` to the purchase order entry ONLY, never the `SC_Data.Product` entry.
2. Part names: this story is implemented only after Epic 14 merges and Epic 12 integrates forward (the lead sequences it; the implement stage starts on a tree that has Epic 14's `SC_Data.Product` entry).
3. Epic 9 A-2 (c), the line-level defer: moved to Story 12.2 [the lead marked the move in Story 12.2's `epics.md` block], with a grant for `python/ocudocket/engine/deliveries.py` and the order-line date columns in both readers. This story does not edit the engine.

**Clarification Needed (this plan HALTs `blocked`, `intent gap`; all three are for the lead or the orchestrator).**
1. **The stop rule's date is read by neither instance reader. This blocks the story.**
   - Measured on the supplied CSVs, the AC's figures come only from the order's `RequestShipDate`: 172 lines, 48,640 units, $343,457.50, deadline 2026-12-13; Dec 14: 166 lines, $329,175.00. With the order's requested delivery date the result would be 177 lines, $350,485.00 and 2026-12-12.
   - The rows also need the order's `SupplierId`.
   - Both readers read `SC_Data.PurchaseOrder` as only `uid, orderStatus, requestedDeliveryDate`. The recompute reads it through `tables.py` `COLUMNS`, and the rows through `Flow/Lists.cls` `TableRows` L330. `ListsSqlTest` and `ListsReaderTest` pin the two equal (AD-21).
   - **Recommended:** a grant for 12.1 to add `"supplierId": "SupplierId", "requestedShipDate": "RequestShipDate"` to that `COLUMNS` entry, and the same two columns to the one PurchaseOrder literal in `Lists.TableRows`. That is one line, four lines away from Epic 14's Product line. The product's `PurchaseOrder` has both properties: `SC.Core.Data.PurchaseOrder.supplierId` and `SC.Core.Data.Order.requestedShipDate`. Inference: the loader fills `requestedShipDate` as it does for `SalesOrder`.
   - Alternative: Epic 14 or a later story carries the columns, and 12.1 waits.
2. **Part names arrive only with Epic 14's merge.**
   - Until then the instance reads `SC_Data.Product` whole under its own column names, so `Name` exists in tier 1 but not on a stack.
   - **Recommended:** start 12.1's implement after Epic 14 merges and Epic 12 integrates forward. The alternative is a byte-identical copy of Epic 14's two Product lines, granted to 12.1.
   - Never show part uids: the AC says plain names.
3. **E9 A-2 (c), line-level defer: needs an engine edit, recommended for Story 12.2.**
   - In the supplied data, the 114 orders behind the 172 lines also hold 70 lines of other parts (PART001, 003, 004, 008, 015, 016). A defer must therefore move line dates, not order dates.
   - `deliveries.on_order` reads only the order's date (L123). The value on order would then not fall to $72,437.00 after a defer.
   - **Recommended:** route to Story 12.2, as a `DW-n` bullet under its ACs, with a grant for `engine/deliveries.py` (`on_order`: a line's own `requestedDeliveryDate` when recorded, else its order's). Add the `PurchaseOrderLine` reader columns in both readers. No supplied figure changes, because no line records its own date.
   - Nothing of it is in 12.1.

**Architecture decisions:**
- AD-2: found by convention; this story adds files only, plus the DW-424 edit.
- AD-4: the engine's covered parts; no engine function.
- AD-6: one issue KPI raises the issue.
- AD-15: keys and typed values; the server renders.
- AD-21: figures only in `expected/`; the README check; both readers agree.
- AD-27: uid `stop-buying__all`. Once settled, it does not come back before a restore (#9, E-45).
- AD-28: one shape; a kind adds nothing to `contract/`, `Api` or `web/`.
- AD-22: tiers.
- Conventions rows: "Items of step 2a", "Catalogs", "Expected answers", "Declarations" and "Rounded figures" (no `ROUNDED` here: every kind figure compares exactly).

**Decided in-stage:**
- (a) E9 A-2 (F-1), cover resting on overdue shipments: it may cancel lines. The kind takes the engine's covered set as it is (AD-4). Measured: without the overdue shipments, PART002 and PART007 stop being covered on Dec 11, which changes the AC's 10 parts and 172 lines. Excluding them is therefore not this stage's to decide. The forecast note already qualifies the cover.
- (b) E9 A-2 (F-11), substitute-only parts: also the engine's set, unchanged. Measured: no BOM row of the supplied data is alternate, and no covered part has zero need on either date, so there is no effect on any figure. Reopen if a dataset holds a covered part whose only BOM rows are alternate.
- (c) E9 A-2 (F-7): the rule is decided. A line's own requested delivery date wins over its order's when recorded. Where it goes is in Clarification 3.
- (d) "Name the ten covered parts": the facts state the count, "10 parts", and the rows name each part. A fact cannot hold text (spine row "Items of step 2a", U-81), so the mockup's sentence listing the ten names is left out. No observable figure changes.
- (e) The kind reads `RequestShipDate` and `SupplierId` from the order rows itself. The stop rule is not an engine quantity, and the AC forbids a new engine function. It reads `Name` from the Product and Supplier rows.
- (f) The kind's expected file holds only what the kind owns. The 212, 57,611 and $415,894.50 stay in `step-2a-engine.json` (`supply.covered.on-order.*`) and are not restated. The tier 1 test cross-checks the engine file's `decision-order.stop-buying.*` inputs against the item.
- (g) The README part is `37-stop-buying.md`, after `35-decisions` and `36-no-undo`. The number is an inference, since no convention exists.
- (h) No `.option.<id>.result` key in 12.1. Story 12.2 owns the press result.

**Figures (`stop-buying.json`, names match `plugins.FIGURE_NAME`):** `stop-buying.covered.parts` (10), `stop-buying.stoppable.lines`, `.units`, `.value`, `stop-buying.deadline`, `stop-buying.after.value`. Dec 11: 10, 172, 48640, "343457.50", "2026-12-13", "72437.00". Dec 14: 10, 166, 46640, "329175.00", "2026-12-15", "86719.50". Measured with the CSV reader and the engine. The Dec 14 deadline is worked but stated by no PRD, so it is reviewed here once (S-7).

**Integration ACs:** no shared service. The module is a plug-in. Consumes: `engine.supply.supply`, `engine.deliveries`, `engine.stock`, `items`, `plugins`, `Flow.Shape`, `Flow.Lists`, `Api.Decisions`, `IssueKpiDeclaration`. Consumed-by: Story 12.4 (the effect cap is sized from this item), Story 12.2 (`plan`, Approve, the press result), and Story 12.3 (none). The consumer AC is the tier 2 `StopBuyingListTest`, which reads the served list against `expected/`.

**Extend, don't copy:**
- `stop_buying.py` holds its own `_minimum`, `_whole` and `_names`, which resemble helpers of `kinds/shipping_rule.py`. A shared module would have to edit the contended `python/ocudocket/kinds/shipping_rule*` or add an engine function (both forbidden), and the two differ on purpose: a missing setting is the default here.
- The declaration and catalog follow `CandidateKpiFixture` `DeclarationSource` and `CatalogSource`, and `Text/StormWarning.cls`.
- The tier 1 tests follow `test_storm_warning*.py`, `test_expected.py` and `test_readme_humidity.py`.
- DW-424's test extends `IssueKpiTest`'s every-loaded-KPI loop.
- The cross-route test reuses `CandidateKpiFixture.LoadHeads`, `ListsCase.ListNow` and `DecisionsAreaTest.Served`.

**Ledger inbox:** DW-424 is addressed: the `IssueKpiDeclaration` and `IssueKpiTest` tasks and the last AC. DW-436 moved to Story 12.0 (done). None is declined.

**Footprint extensions planned:**
- `src/OcuDocket/Ops/IssueKpiDeclaration.cls` (DW-424)
- `src/OcuDocket/Test/Flow/IssueKpiTest.cls`
- `src/OcuDocket/Test/Ops/FigureGateTest.cls`
- `python/tests/test_reference_figures.py`
- with Clarification 1: `python/ocudocket_io/tables.py` (the PurchaseOrder entry only) and `Flow/Lists.cls` (the PurchaseOrder literal only)

## Verification

**Setup:** every call exports `TMPDIR=<stage scratchpad>`. Fresh tree `D` (`ocd-121`) and the class call C on stack `s121`, as in spec 10.6's Verification "Setup". Only ONE throwaway stack at a time, never slot A.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/clock.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `cd python && python3.12 -I -B -m unittest discover -s tests -t . -p "test_*.py"` -- expected: OK.
- (loop) Slot A, compile only: `iris_server_info` on `ocudocket-slot-a` (2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` in `SC` for each new or changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s121 --from "$D" > "$TMPDIR/s121.log" 2>&1; echo rc=$?` -- expected: rc=0, attempt=1.
- (loop) On `s121`, one class per call: `OcuDocket.Test.Flow.StopBuyingListTest`, `OcuDocket.Test.Flow.IssueKpiTest`, `OcuDocket.Test.Flow.CandidateKpiTest`, `OcuDocket.Test.Ops.FigureGateTest`, `OcuDocket.Test.Flow.ListsReaderTest`, `OcuDocket.Test.Api.DecisionsAreaTest` -- expected: each total equals its `Test` methods, 0 failed. Run `bash ci/stack.sh restore --name s121` between classes that change the install record.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) On `s121`: `OCD_TIER_STACK=s121 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/decisions.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --list`, then on a fresh `s121`, one call per class and script, in batches that each finish inside 10 minutes -- expected: totals equal, 0 failed, scripts rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.
- (once) `bash ci/stack.sh down --name s121` -- expected: gone from `ci/stack.sh ls`.

**Shared surfaces:**
- the plug-in scan at step 2a (it now lists `stop-buying`): `test_plugins`, `ci/install-tier/decisions.sh`, and every `CandidateKpiFixture.LoadHeads` user, whose step 2a recompute now writes a `stop-buying__all` record;
- the loaded issue KPIs (`OcuStopBuying`): IssueKpiTest, CandidateKpiTest, `Reconciler.Pending`;
- the catalog prefixes (`ci/catalogs.py`);
- the expected file list (FigureGateTest);
- the watched figures (`test_reference_figures`);
- with Clarification 1, the PurchaseOrder statement (ListsSqlTest, ListsReaderTest, the agreement).

The implement stage searches the test trees for each of these. Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19), each reverted:**

| Mutation | Red test |
| --- | --- |
| Drop the "nothing shipped" condition (178 lines) | `test_stop_buying` figures |
| Compare `RequestShipDate >= asOf` | `test_stop_buying` (the ship-date-on-as-of edge) |
| Second option labeled `recommended` | `test_stop_buying` options |
| Remove the listing refusal from `Check` | `IssueKpiTest` forcing method |
| `stop-buying.stoppable.value` off by one cent in the README | `test_readme_stop_buying` |
| `deadline` set to the as-of date (the item moves to "Today") | `StopBuyingListTest` |

**Mutations run (Rule 19), each applied, observed red and reverted (the tree byte-identical):**

- mutation: drop the "nothing on its order has shipped" condition from `_worked` (`python/ocudocket/kinds/stop_buying.py`) -- red: `tests.test_stop_buying` (8 tests: figures, options, rows, stop rule, part-shipped edge, deadline); reverted with `cp`.
- mutation: compare `order["ship"] >= as_of` -- red: `tests.test_stop_buying` EdgeTest ship-date-on-as-of and nothing-stoppable, and the Monday figures; reverted with `cp`.
- mutation: label the second option `recommended` -- red: `tests.test_stop_buying` options (and every test that builds the item: two recommended options are refused by `items`); reverted with `cp`.
- mutation: `<!-- expected: ... stop-buying.stoppable.value -->$343,457.51` in `docs/readme/37-stop-buying.md` -- red: `tests.test_readme_stop_buying` (the README check); reverted with `cp`.
- mutation: the stoppable value one cent high in `_figures` (`"value": _money(value + Decimal("0.01"))`) -- red: `tests.test_stop_buying` figures, item-states-figures and options (AC facts and money at risk); reverted with `cp`.
- mutation: the cancel option's amount `None` -- red: `tests.test_stop_buying` options (Friday and Monday); reverted with `cp`.
- mutation: the defer note key set to the cancel note -- red: `tests.test_stop_buying` notes on cancel, defer and keep (Friday and Monday); reverted with `cp`.
- mutation: `changedBy` of the line rows `["cancel"]` -- red: `tests.test_stop_buying` rows (Friday and Monday); reverted with `cp`.
- mutation: the row sort key by requested ship date only -- red: `tests.test_stop_buying` rows, which compares the whole order (ship date, part, line) of an independent sort; reverted with `cp`.
- mutation: `deadline` the latest instead of the earliest ship date -- red: `tests.test_stop_buying` deadline edge and the figures of the file, both dates; reverted with `cp`.
- mutation: the minimum days fixed at the default whatever the setting -- red: `tests.test_stop_buying` EdgeTest minimum days (137 stoppable lines at 60); reverted with `cp`.
- mutation: the shipped orders keyed on covered lines only -- red: `tests.test_stop_buying` (a shipment line of another line of the order); reverted with `cp`.
- mutation: every purchase order's ship date parsed, not only the covered lines' -- red: `tests.test_stop_buying` EdgeTest malformed ship date; reverted with `cp`.
- mutation: `Check` without the listing refusal (`If 0 Quit`) in a copy of the release tree reloaded on `s121` -- red: `OcuDocket.Test.Flow.IssueKpiTest` `TestACubeWithNoListingIsRefusedAndNoKpiIsDefined` (5 assertions); the worktree file was never touched.
- mutation: `deadline` set to the as-of date in a copy of the release tree reloaded on `s121` -- red: `OcuDocket.Test.Flow.StopBuyingListTest` `TestStopBuyingIsFirstUnderThisWeek...` ("the list holds the group This week"); the worktree file was never touched.

**Ruled in-stage (fixtures):** the real stop buying decision is raised beside the test kinds by every recompute at step 2a, at every minimum days (the minimum days cannot quiet it: 172 stoppable lines at 14 and 21, 137 at 60 or more). `OcuDocket.Test.Product.CandidateKpiFixture.QuietKinds` (called by the new hook `IssueKpiFixture.QuietKinds` between the declarations and the first recompute of `LoadHeads`) writes a withdrawn `stop-buying__all` record, which the candidate writer leaves alone (AD-27), and `UnloadHeads` removes it. Without it `ApproveFlowTest` and `DecisionFlowTest` fail on "no task and no analysis process waits" (the real issue's analysis waits). The record's detail is written without Python: a rules-core call in `LoadHeads` loads the Python package into the process before `ApproveTest` copies its plug-in, which the bridge refuses. A test of the real kind (`StopBuyingListTest`) does not load the fixture through `LoadHeads`, so the quiet record cannot hide a defect of the kind.

**QA stage (QA), 2026-12-08:** no test file was added: each AC already has a pinning test. One mutation per AC was applied to a copy-backed file (tier 1) or to the throwaway stack `q121` (tier 2), observed red, reverted, and the tree confirmed byte-identical (`git status --short` empty, file hashes equal). Tier 1 files by name: `python/tests/test_stop_buying.py`, `test_stop_buying_catalog.py`, `test_readme_stop_buying.py`, `test_reference_figures.py`, `test_readers.py` (32, 13, 6, 21 and 12 tests, all OK). Tier 2 on `q121` (all passed before and after): `OcuDocket.Test.Flow.StopBuyingListTest` (3), `IssueKpiTest` (14), `Ops.FigureGateTest` (3), `Flow.ListsReaderTest` (1).

- mutation (AC 1, stop rule): drop `line["order"] not in shipped_orders` in `_worked` -> `tests.test_stop_buying` red (9: figures, item figures, options, rows, stop rule, both shipment-line edges, decision-order inputs).
- mutation (AC 2, facts, deadline and money): the deadline the latest instead of the earliest ship date (`max`) -> `tests.test_stop_buying` red (7 on Friday and Monday: figures of the file, item figures, deadline edge).
- mutation (AC 3, options and effect): the effect's `after` set to the value on order before -> `tests.test_stop_buying` options test red (Friday and Monday). Short form: `option.cancel.short` reworded -> `tests.test_stop_buying_catalog` `test_the_title_and_the_short_form_are_the_quoted_words` red.
- mutation (AC 4, notes): the expiry note dropped from the first fact -> `tests.test_stop_buying` facts and notes test red (Friday and Monday).
- mutation (AC 5, rows): `changedBy` of the line rows `["cancel"]` -> `tests.test_stop_buying` rows test red (Friday and Monday).
- mutation (AC 6, Monday): `ship > min(as_of, "2026-12-11")`, which leaves Friday unchanged -> `tests.test_stop_buying` red on `MondayTest` only (6: figures, item figures, deadline, options, rows, stop rule).
- mutation (AC 7, tier 2 cross-route): the module on `q121` raising `deadline` = the as-of date -> `OcuDocket.Test.Flow.StopBuyingListTest:TestStopBuyingIsFirstUnderThisWeekWithTheMoneyAtRiskAndTheDeadlineOfTheFile` red ("the list holds the group This week"); the module restored (same md5) and the class green again.
- mutation (AC 8, README): `$343,457.50` -> `$343,457.51` behind the stoppable value marker -> `tests.test_readme_stop_buying` README check red.
- mutation (AC 9, DW-424): `Check` with the listing refusal replaced by `If 0 Quit`, loaded on `q121` -> `OcuDocket.Test.Flow.IssueKpiTest:TestACubeWithNoListingIsRefusedAndNoKpiIsDefined` red (5 assertions plus an error); the class reloaded from the worktree file and the class green again (14 of 14).
- mutation (readers, supplementary): drop `requestedShipDate` from the purchase order entry of `tables.COLUMNS` -> `tests.test_readers` `test_the_map_is_the_one_measured_on_an_instance` red.

**Code review 1 (2026-12-09), mutations of the patched and added pins, each applied to a copy-backed file (tier 1) or inside stack `cr121` (tier 2), observed red and reverted (file hashes equal, `git status --short` unchanged):**

- mutation (A, window): `window` is `deliveries.on_order(...)` without `supply._on_order_in_window` -> `tests.test_stop_buying` `EdgeTest.test_a_line_requested_after_the_horizon_is_not_on_order_and_not_stoppable` red.
- mutation (A, on-order pin): `on_order = list(window)` (not kept to covered parts) -> `tests.test_stop_buying` `test_the_lines_on_order_are_the_engines_covered_lines_on_order` red (Friday and Monday).
- mutation (B / AC 5, dates): the delivery cell written as `items.date(line["ship"])` -> `tests.test_stop_buying` rows test red (Friday and Monday).
- mutation (B / AC 5, supplier): the supplier cell holds the part's name -> `tests.test_stop_buying` rows test red (Friday and Monday).
- mutation (K): `covered = set(found["covered"][1:])` -> `tests.test_stop_buying` `test_the_item_states_the_figures_of_the_file_and_of_the_engine_file` red (Friday and Monday).
- mutation (H2 / AC 3, defer): `option.defer.name` without `{horizon}` -> `tests.test_stop_buying_catalog` `test_cancel_and_defer_name_the_lines_and_defer_names_the_horizon_it_moves_them_past` red.
- mutation (F): `_orders` back to `row.get("RequestShipDate")` -> `tests.test_stop_buying` `test_a_purchase_order_table_without_the_ship_date_column_fails_and_withdraws_nothing` red.
- mutation (C / AC 7, order): in `cr121`'s installed module (`/durable/iris/mgr/python/ocudocket/kinds/stop_buying.py`, by `docker cp`), `"stoppable": stoppable[:1]` (money at risk $2,750.00, below the shipping rule's) -> `OcuDocket.Test.Flow.StopBuyingListTest:TestStopBuyingIsFirstUnderThisWeekWithTheMoneyAtRiskAndTheDeadlineOfTheFile` red ("This week holds the two step 2a decisions in the order of the step 2a engine file", "stop buying is first under This week"); the module copied back (md5 equal to the working tree's) and the class green again (3 of 3). The worktree file was never touched.

Review re-runs (2026-12-09): `bash ci/tests/python-unit.test.sh` rc=0 (1027 tests); `bash ci/static-checks.sh` rc=0; layers, signature, catalogs, steps and clock checks rc=0; slot A compile of `Text.StopBuying`, `Test.Api.ShippingRuleCase` and `Test.Flow.StopBuyingListTest` clean; on stack `cr121` (fresh tree 93c526e4, `up` attempt=1, torn down): `StopBuyingListTest` 3 of 3, `Api.ShippingRuleTest` 6 of 6.

## Auto Run Result

Status: done
Blocking condition: none

Finalized by the Epic 12 runner after the docker pause (orchestrator re-dispatch 2026-12-09): the reviewed diff below was left uncommitted by the implement stage when Docker hung; the runner ran the remaining `(once)` commands on the unchanged tree and made the finalize commit (spec plus the reviewed diff, nothing else).

Implemented: the `stop-buying` kind (`python/ocudocket/kinds/stop_buying.py`), its catalog (`Text/StopBuying.cls`), declaration (`Ops/StopBuyingKpi.cls`), two expected files, README part `docs/readme/37-stop-buying.md`, tier 1 tests, the tier 2 `StopBuyingListTest`, the DW-424 `Check` listing refusal with its `IssueKpiTest` methods, the two purchase order columns in both readers, and a quiet-record fixture hook so the real kind does not disturb tier 3 flows (see "Ruled in-stage").

Review: 36 findings, 0 high, 3 medium, 33 low; 3 medium and 8 low patched, none deferred, the rest rejected with reasons in the triage log.

Verified after the last patch (implement stage): `ci/tests/python-unit.test.sh` rc=0 (1023 tests); `ci/static-checks.sh`, layers, signature, catalogs, steps and clock checks rc=0; `ci/tests/*.test.sh` sweep (a-m and n-z) no RED.

`(once)` runs by the runner on the finalized tree (2026-12-09): `bash ci/tier.sh 3` exit 0 (10 classes, 72 methods, 6 scripts, 3062 s). `bash ci/tier.sh 2`: 89 classes, 883 of 890 methods, 15 scripts all rc=0 (`ci/tier2/decisions.test.sh` among them); the unit tests are red in `OcuDocket.Test.Flow.ShippingRulePlanTest` only (Epic 13's test: its generated command overrides `AwaitAction` as a `ClassMethod`, which Story 12.0 made an instance `Method`, ERROR #5477), with `OcuDocket.Test.Ops.AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` failing after it. The red is inherited from the Epic 13 integrate-forward (83584053), not this story: the same 24 failed asserts appear on a stack of HEAD 330a7e0e (without this story) plus the one-word `Method` fix (tree 35669e61), and `AfterInstallTest` passes alone on this story's tree. It goes to a fix-forward story (Story 12.6); this story does not change `ShippingRulePlanTest`.
