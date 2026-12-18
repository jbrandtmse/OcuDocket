---
title: 'Story 10.8: Epic 9 deferred cleanup, part 2: the on-time members and the repeat install'
type: 'chore'
created: '2026-12-06'
status: 'done'
baseline_revision: 'c345f0bbbc3e5f92745a8a8f516461e019b84486'
baseline_commit: 'c345f0bbbc3e5f92745a8a8f516461e019b84486'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred:
  - summary: >-
      E8 finding 9's other two places are outside this story's AC: the basket level of OcuDocketSalesLines is the product's name
      (BI/SalesLines.cls BasketName), so two products with one name are one basket, and the Superset report groups by supplier name.
    evidence: |-
      Plan 2026-12-06: the AC names the on-time read only. The basket's lines appear only in the revenue tile's counted text (no task-check row);
      recommended to the lead: close wontfix-accepted, reopen_if=a loaded dataset holds two products or two suppliers with one name.
    location: src/OcuDocket/BI/SalesLines.cls
    severity: low
  - summary: >-
      A repeat install over a sales order line at another price stops with "the reference figures could not be worked out" (stock.py
      unit_prices "two prices"), not the figure message; no planned action changes a price (inference).
    evidence: |-
      Epic 2 retro R-4. Not measured in this plan. The AC's Given (main tables at the manifest's counts, the change an applied action makes)
      is pinned with the remove-expired-stock row shape. reopen_if=a story plans an action that writes a sales order line's price.
    severity: low
---

<intent-contract>

## Intent

**Problem:** The on-time KPI's rows are matched by supplier name: two suppliers with one name merge (each row takes the other's total and one uid's README key), and nothing pins a supplier with deliveries and none on time (Epic 5 A-2, findings 2 and 3; E8 finding 9). Nothing pins what a repeat install does once an applied action has changed product rows (Epic 2 A-8, R-4; decided by the Epic 10 lead: it stops with the plain figure message, per AD-12).

**Approach:** Measured on throwaway stack `p108` (Design Notes 1): the product's expanded read answers only `{label, value}`, the label being the level member's name, so the key must be the member name. Add a supplier-key level to the on-time cube (member name = `supplierId`) for the KPI to expand over, keep the named level for the dashboard, take a share's rows from its total's members keyed by that label, and show each row by the supplier's name. Pin the repeat install with a new install-tier case; the installer already behaves as the spine says (measured), so it needs no code change.

## Boundaries & Constraints

**Always:** Rows come from the total's members in the read's order (uid order); a member's key is its label; the shown name comes from `SC_Data.Supplier` (the uid when it has none). The contract's Kpi and task-check shapes are unchanged (`rows[].name`, `value`, `counts`; `checked`, `now`, `expectedKey`). The dashboard pivot stays on `[Supplier].[H1].[Supplier]`. Tests make their own `zz-` rows through the data API and delete them, and leave the cube built by a Recompute through the gate. Tier 2 and install-tier runs happen only on this session's `ci/stack.sh` stacks.

**Never:** Edit a contended path (`Flow/Changes|Command|Feed|Outcome|Reconcile|Reconciler|Weather|Recompute.cls`, `Api/Feeds*`, `Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`, `web/**`). Change `Installer.cls` or `Figures.cls`. Write an `SC_` table from product code. Run a test on slot B. Change what a repeat install promises.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Shared name | `zz-ontime-a` named as `SUP-0002` ("Golden Oven Bakery"), 2 delivered shipments, 1 on time | Tile and task check 1: two "Golden Oven Bakery" rows; SUP-0002 keeps 186 of 292 (63.7%) and key `on-time.sup-0002`; `zz-ontime-a` has 1 of 2 and key `on-time.zz-ontime-a` | none |
| None on time | `zz-ontime-b`, 2 delivered shipments, none on time | Its row is listed: 0 of 2, the share `Formatter.ShareFigure(0, 2)`, key `on-time.zz-ontime-b` | none |
| Member missing from the count read | values whose count array lacks a member the total has | That row's count is 0 | none |
| Count read has no value | `{"noValue": true}` count, total with members | One no-value row per total member (was: no rows) | none |
| Total read has no value | count with members, `{"noValue": true}` total | One no-value row per count member (unchanged) | none |
| Repeat install over a changed row | Stack `OCUDOCKET_STEPS=1`; executor sets lot `dfed08d5-0030-47df-8786-98d6baad9e6b` quantity 320 to 0 | `Installer.Install()` returns the figure stop: "...The first figure that differs is step-1-engine/stock.on-hand.lots: the install works out 118, and expected/supplied/2026-12-11/step-1-engine.json says 119. Install OcuDocket on a clean instance..." | Error status; `table_state` identical, the lot still 0, `InstallEnded()` unchanged, `GET /v1/status` 200 |
| Repeat over unchanged rows (control) | Same stack, before the change | `Install()` returns OK | none |

</intent-contract>

## Code Map

- `src/OcuDocket/BI/OnTime.cls` -- XData L11-35: `[Supplier]` level (sourceProperty `supplierId`, `Name` isName via `SupplierName` L56-62) is the dashboard's. Add dimension `SupplierKey`/H1/level `SupplierKey`, `sourceProperty="supplierId"`, `sort="asc"`, no name property (measured: labels `SUP-0001`...). `SupplierName(uid)` is the display lookup to reuse.
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- `Members` L263-291 (count-driven, `totals(entry.label)` local array: merges duplicates, `<SUBSCRIPT>` on ""); `Answer` L166-185 row `name` = `member.label`; `CheckRows` L189-200 key `Slug(member.label)`.
- `src/OcuDocket/Ops/OnTimeKpi.cls` -- `DimensionLevel` L33; `CheckRows` L48-57; `UidOf` L78-83 (name to uid; remove); doc L1-13 and L45-47.
- `src/OcuDocket/Ops/RevenueByBasketKpi.cls` L41-48 -- uses `Members(...).label` (must stay the basket name: default `MemberName` is the key).
- `src/OcuDocket/Product/Kpis.cls` `Entries` L88-100 -- unchanged (the answer carries no key).
- `src/OcuDocket/Test/Api/OnTimeCheckTest.cls` -- `ValuesOf` L80-90 builds labels from names (switch to uids); `TestASupplierNameThatNoSupplierHoldsHasNoKey` L200-212 (replace).
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` L269-298 -- "count has no value: no rows" (L287-290) flips.
- `src/OcuDocket/Test/BI/OnTimeTest.cls` -- L130 level pin; `TestTheCubesCountsEqualTheEnginesForEverySupplier` L235-294 maps labels through names (labels are uids now); L200 keeps `supplier`.
- `src/OcuDocket/Test/BI/DashboardsTest.cls` L184-215 -- correlates pivot, reader and tile by name; map the reader's uid to `SupplierName`.
- `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls` L1-50 -- model for the new class (install guard, steps "0 1", `RunDeclarations`, gate rebuild). `Test/Flow/ExecutorTest.cls` `Make` ~L110 and `Product/DataApi.cls` `Create`/`Delete`/`PathOf` -- how a test makes and removes product rows; `Product/DataModel.cls` for required fields.
- `ci/tier2/on-time.test.sh` -- HTTP as sam; tier 2 mode gets the shared-name rows (not the fresh mode).
- `src/OcuDocket/Ops/Installer.cls` `Install` L77-135, `Ops/Figures.cls` `CompareFigures` L75-99 -- READ ONLY (the behavior pinned).
- `ci/install-tier.sh` L5, L15, L17-31, L123, L132-162 (flags, usage, one-case check, dispatch); `ci/install-tier/on-time.sh` (stack-case pattern); `ci/install-tier/lib.sh` `table_state` L656, `session_lines` L128.
- `.github/workflows/ci.yml` `install-probes` L195-262 (timeout 85, comment, steps); `ci/tests/package-files.test.sh` L19-21, L278, L308, L449-450; `ci/tests/install-tier-cli.test.sh` L5, L28, L38, L79, L108-109.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- section 2 ends at E-134; `ci/tests/addendum.test.sh`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/BI/OnTime.cls` -- add the `SupplierKey` dimension; update the doc comment -- a level whose member name is the key.
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- add `MemberName(key)` (default: the key); `Members` returns `{key, label: MemberName(key), figure[, counts]}`, empty when `DimensionName` is empty; for a share iterate the total's members (the count's when the total read is not an array), look counts and totals up in `%DynamicObject` maps by label, a member absent from an answered count read counts 0, a read with no value gives no-value rows; `CheckRows` keys by `Slug(member.key)` -- one generic rule for every share.
- `src/OcuDocket/Ops/OnTimeKpi.cls` -- `DimensionLevel = "[SupplierKey].[H1].[SupplierKey]"` (name stays `supplier`); `MemberName` = `##class(OcuDocket.BI.OnTime).SupplierName(key)`; `CheckRows` key `on-time.<key lower>` ("" for an empty key); remove `UidOf`; correct doc comments.
- `src/OcuDocket/Test/BI/OnTimeMembers.cls` -- NEW helper (not a test): `Make()` creates `zz-ontime-a` (SUP-0002's name) and `zz-ontime-b` with two delivered shipments each (a: one on time, one a day late; b: both late) through `DataApi`, then one Recompute through the gate; `Remove()` deletes every `zz-ontime-` row and sends one Recompute; both safe to repeat.
- `src/OcuDocket/Test/BI/OnTimeMembersTest.cls` -- NEW tier 2 class (steps "0 1" saved and put back, install guard): after `Make`, the tile (`OnTimeTest.Tile`) and task check 1 (`CheckRows` over `OnTimeTest.Values()` and the Kpi area's task checks) give the matrix's shared-name and none-on-time rows, eight rows in uid order; `OnAfterAllTests` calls `Remove` and asserts six rows again.
- `src/OcuDocket/Test/Api/OnTimeCheckTest.cls` -- build values with uid labels; replace the name test with: a member missing from the count read counts 0; an unknown key shows the key as its name and has no expected value; two members with one name keep their own keys.
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` -- the count-no-value case expects one no-value row per total member.
- `src/OcuDocket/Test/BI/OnTimeTest.cls`, `src/OcuDocket/Test/BI/DashboardsTest.cls` -- level pin; uid labels mapped to names.
- `ci/tier2/on-time.test.sh` -- tier 2 mode only: after its checks, `Make` in a session, `GET /v1/kpis` and `/v1/kpis/task-checks` as sam show the matrix's two new rows (contract-valid), `Remove` in the exit trap.
- `ci/install-tier/repeat.sh` -- NEW case `--repeat` (header documents it): `up --env OCUDOCKET_STEPS=1` from the tree; control repeat OK; then `table_state` and `InstallEnded()` read; the executor plan of the matrix (result `done`); `Install()` in a session: the status text equals the matrix's message; `table_state` identical, the lot 0, `InstallEnded()` unchanged, status 200; down in a trap; prints `repeat_seconds=`.
- `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh` -- the `--repeat` flag, usage, one-case rule, dispatch and their pins.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- an `install-probes` step for `--repeat`; raise `timeout-minutes` by the case's local seconds taken at twice and rounded up to 5 minutes (DW-121), with the comment and the pins (modes, timeout, mutant).
- `addendum.md` -- next free E-row (E-135 at plan time): the measurements of Design Notes 1 and the case's seconds; run `ci/tests/addendum.test.sh`.

**Acceptance Criteria:**
- Given a stack with step 1 on and two suppliers sharing a name plus one with deliveries and none on time, when the tile and task check 1 are read over HTTP and in-process, then every supplier has its own row with its own counts and key, in uid order, and no row is matched by name.
- Given the supplied data alone, when `ci/tier2/on-time.test.sh` (both modes), `OnTimeTest`, `OnTimeCheckTest`, `OnTimeRecomputeTest`, `DashboardsTest` and `KpiAreaTest` run, then each passes unchanged in what it asserts of the six suppliers.
- Given an instance where an applied action changed a product row with the main tables at the manifest's counts, when the installer runs again, then it stops with the plain figure message and changes no product row and no install-ended record, pinned by `--repeat`.

### Review Findings

Code review 2026-12-06 (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 26 raw findings, 9 entries kept, 0 decision-needed, 0 defer).

- [x] [Review][Patch] (medium; fix-risk low: test-only assertions; in-story) The served half of the first criterion cannot fail against the old name-matching code: after `Make`, the tier 2 HTTP block checks names, rows 6 and 7 and two inequalities, and `TestTaskCheckOneServesTheEightRowsInTheKpiArea` checks `checked` and `now` only. Old `Members` + `UidOf` give SUP-0002 "186 of 2" and the `zz-ontime-a` row SUP-0002's README value, and both still pass. The key reaches the served task check only as `expected` and `mark` [ci/tier2/on-time.test.sh:431, src/OcuDocket/Test/BI/OnTimeMembersTest.cls:1095] (blind-hunter+verification-gap+acceptance-auditor)
- [x] [Review][Patch] (low; mechanical) A doc comment line of `OnTimeKpi` is 188 characters, although the triage log says it was re-wrapped [src/OcuDocket/Ops/OnTimeKpi.cls:7] (blind-hunter+verification-gap+acceptance-auditor)
- [x] [Review][Patch] (low; mechanical) The dashboards source test's module docstring still says every pivot mirrors its KPI's levels; the on-time pivot now lists the named level, not the KPI's [python/tests/test_dashboards_source.py:1] (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] (low; mechanical) The install-tier CLI test's header and PASS line say "fourteen case files"; `ci/install-tier/` holds fifteen and `lib.sh` [ci/tests/install-tier-cli.test.sh:12,129] (all four layers)
- [x] [Review][Patch] (low; fix-risk low) The `--repeat` row "the stop of a repeat carries no remains sentence" can never fail: on a step 1 stack `Installer.Remains()` names four custom objects, the row looks for OcuSetting alone, and `installer_text`'s status is not checked [ci/install-tier/repeat.sh:104-108] (blind-hunter+edge-case-hunter)
- [x] [Review][Patch] (low; mechanical) `TestTheCubesCountsEqualTheEnginesForEverySupplier` lost its `Continue` after a member that is no supplier, so one bad label piles up unrelated failures [src/OcuDocket/Test/BI/OnTimeTest.cls:254] (edge-case-hunter)
- [x] [Review][Patch] (low; Rule 19) The second criterion has no `mutation:` line [spec ## Verification] (verification-gap)
- [x] [Review][Patch] (low; mechanical) The tier 2 script's header says it exits non-zero only when `on_time_fails` > 0; the exit trap also exits 1 after `on_time_fails=0` when `Remove()` fails [ci/tier2/on-time.test.sh:12] (blind-hunter)
- [x] [Review][Patch] (low; mechanical) `OnTimeCheckTest`'s class doc leaves out the empty-key test [src/OcuDocket/Test/Api/OnTimeCheckTest.cls:7] (blind-hunter)

Applied in the review pass:
- The medium is closed by two changes. `TestTaskCheckOneServesTheEightRowsInTheKpiArea` now asserts each row's `expected` and `mark`: the six rows carry the README value and `matches`; the two extra rows carry no value and `differs`, since `Marks` marks every compared row. The tier 2 block now checks that the six tile rows are as they were before `Make`, and the same `expected` and `mark` pattern.
- The `--repeat` row now looks for the sentence's start, read with its status checked, as `adapter.sh` does.
- `Continue` is back in the cube-counts test.
- The doc and comment text is corrected.
- The mutation lines are under `## Verification` (CR).

Rejected:
- `false` A KPI defined before this change keeps the old level when the declarations run again (verification-gap): measured on throwaway stack `c108`. With `DimensionLevel` set to `[Supplier]`, `RunDeclarations` PUT the definition and the labels became names. Set back, it PUT `[SupplierKey]` and the labels were uids again.
- `false` A missing SUP-0002 silently leaves the shared-name case untested (edge-case-hunter): `OnTimeMembersTest` asserts eight uids and equal names at rows 1 and 6, and the tier 2 block compares the names, so both go red.
- `false` `OnTimeMembersTest` fails instead of skipping on an install without the engine file (edge-case-hunter): the class runs only on the supplied install, like `OnTimeTest`, whose figures it reads; a loud failure elsewhere is intended.
- `low` A count read with no value gives rows "No share: the total is 0." with "0 of N", and task check 1 marks them differs (blind-hunter+edge-case-hunter): the matrix asks for no-value rows; a count read answers 500 only on data with no on-time shipment at all, never on the supplied data, where task checks compare; the wording is the catalog's no-value text that the KPI's figure already shows in that state; a fix adds a branch and a text decision. reopen_if: a loaded dataset whose on-time count read answers 500 while the delivered read answers.
- `low` `DashboardsTest` and `ci/tier2/dashboards.test.sh` match rows by name (edge-case-hunter): no test environment holds two suppliers of one name while they run (the extra rows are removed after their class); DW-351's reopen_if covers a dataset that does.
- `low` A tile with fewer than eight rows stops the method on an invalid OREF (edge-case-hunter): the size assertion has already failed, so the class is red either way; a guard only adds diagnostics.
- `low` Count-only members of a share are dropped (edge-case-hunter): the only share with a dimension is on-time, whose count is a subset of its total; the spine row "KPI members by key" takes rows from the total's members.
- `low` No tier 1 check ties `DimensionLevel` to the cube's `SupplierKey` level (blind-hunter): `OnTimeTest` pins the parameter and that the labels are uids at tier 2; a tier 1 check would be a new test for an earlier signal only.
- `low` Design Notes 6's footprint list lacks `python/tests/test_dashboards_source.py` (acceptance-auditor): the Auto Run Result lists it; the fix edits the spec under review.

## Spec Change Log

## Review Triage Log

### 2026-12-06 - Review pass
- verdicts: 25 findings - high 0, medium 1, low 18, false 4, maybe-false 2
- findings:
  - `[low]` `[reject]` Edge: a count member the total's read lacks gets no row - the on-time count is a subset of the delivered count, so the total holds every member the count holds; the AC takes rows from the total's members. Unreachable on this cube, and the fix adds a branch.
  - `[low]` `[patch]` Edge: `TestTwoMembersWithOneNameKeepTheirOwnKeys` leaves `zz-ontime-same` after an aborted run - the test now deletes the uid before it creates it.
  - `[low]` `[patch]` Edge: `OnTimeMembers.Delete` ignores a failed SELECT - it now returns an error status on a negative SQLCODE.
  - `[low]` `[patch]` Edge: the tier 2 script's exit trap discards `Remove()`'s status - the trap now reads it, prints a FAIL line and exits 1 when it is not ok.
  - `[false]` `[reject]` Edge: `OnBeforeAllTests` failure leaves the step list - the unit-test manager calls `OnAfterAllTests` after a failed `OnBeforeAllTests`, and the saved flag is set before the step list is changed, so the list is put back.
  - `[low]` `[reject]` Edge: `repeat.sh` shows several red rows when the executor step fails - the first red row names the unapplied plan; a guard adds a branch for a cosmetic gain.
  - `[false]` `[reject]` Edge: a newline in the stop text defeats the comparison - the case ran green against the exact text on the stack (rc=0, 69 s).
  - `[low]` `[reject]` Edge: a read entry with a null label aborts `Members` - the product's read always carries a label; no path reaches it.
  - `[low]` `[reject]` Edge: a shipment with no supplier id gives a member "None" and the key `on-time.none` - the old code gave it no key, the new key has no expected value either; the supplied data holds no such shipment (inference).
  - `[false]` `[reject]` Edge: the cube's sort differs from the SQL uid order - the tests ran on the stack with eight rows in uid order, `zz-` after `SUP-`.
  - `[low]` `[patch]` Blind: the tier 2 cleanup never checks `Remove()` - same root cause as the exit-trap row above, patched once.
  - `[low]` `[patch]` Blind: `Delete()` ignores SQL errors - same root cause as the row above, patched once.
  - `[maybe-false]` `[reject]` Blind: the dashboard pivot merges two suppliers of one name - the level's members are keyed by the supplier id, so they likely stay apart; to settle it, read the pivot with the extra suppliers present. If true it is low, and the pivot is unchanged by the Boundaries.
  - `[maybe-false]` `[reject]` Blind: a supplier with no delivered shipment has no row - to settle it, read the total on a supplier with only open shipments; if true it is low and the AC takes rows from the total's members.
  - `[low]` `[reject]` Blind: addendum section 3 lacks the price-path bullet - E-135 and the `deferred:` list already record that it was not measured.
  - `[low]` `[reject]` Blind: `repeat.sh` does not print the executor's cause - same row as the cascade above.
  - `[low]` `[patch]` Blind: `rows[1] is not rows[6]` cannot fail - the clause is dropped, `!=` stays.
  - `[low]` `[patch]` Blind: a 190-character comment line in `OnTimeKpi.cls` - re-wrapped.
  - `[low]` `[patch]` Blind: `ReadOf` is typed `%DynamicArray` and can answer an empty string - the return type is dropped.
  - `[medium]` `[patch]` Gap: the empty-key branch of `OnTimeKpi.CheckRows` has no test - `TestAMemberWithAnEmptyKeyHasNoKeyAndNoExpectedValue` is added; the mutation line is in `## Verification`.
  - `[false]` `[reject]` Gap: the `--repeat` rows for the lot and `InstallEnded()` have no mutation - mutations 4 and 5 name both rows red; `table_state` covers counts and highest IDs by design.
  - `[low]` `[reject]` Gap: criterion 2 has no mutation line of its own - it asserts the six suppliers unchanged and adds no pinning test; mutation 1 reaches the level pin.
  - `[low]` `[patch]` Gap: prefix collision of `zz-ontime-same` with the helper's prefix and a left-over row - same root cause as the leftover row above, patched once.
  - `[low]` `[reject]` Gap: the extra rows' share is built with the production `ShareFigure` - `Formatter` has its own pins; the counts are independent.
  - `[low]` `[reject]` Gap: a count-only member is not tested - same root cause as the first row, unreachable.
  - Intent alignment: descriptive, no finding.

## Design Notes

1. **Measured on throwaway stack `p108`** (`ci/stack.sh up --env OCUDOCKET_STEPS=1`, IRIS 2026.1, taken down). `GET scbi/v1/kpi/values/OcuOnTime?expandDimension=supplier` answers `{"kpiName","expandDimension","values":[{"label","value"}]}`, labels the members' names. After making SUP-0006's 269 delivered shipments late and renaming SUP-0005 to "Golden Oven Bakery", then a cube build: the count read keeps SUP-0006 with `0` (finding 2 not reproduced), and both reads list "Golden Oven Bakery" twice in uid order (186/292 and 159/267), so today's `Members` gives the first row 186 of 267 and `UidOf` gives both rows `on-time.sup-0002` (finding 3 reproduced). A level `SupplierKey` with `sourceProperty="supplierId"` and no name property, added to the cube on the stack, compiled and built (1,777 facts), and a KPI over it answered labels `SUP-0001`...`SUP-0006` with the same counts (SUP-0006 `0`). Repeat install (after a restore): an unchanged repeat returned OK in 0.46 s; after `Executor.Apply({"operations":[{"op":"set","object":"ProductInventory","uid":"dfed08d5-...","values":{"quantity":0}}]})` (result `done`) it returned the matrix's message in 0.44 s, after 17 dataset CHECK lines and no figure line, with counts (120/1,777/7,161 sampled), the lot (0) and `InstallEnded()` unchanged.
2. **Decided in-stage.** (a) The product's read cannot give a key, so the key is the member name of a key level; the named level stays for the dashboard pivot (changing its name would change the pivot's captions). (b) The rows follow the total's members per the AC; a total with no value falls back to the count's members, so only the "count has no value" case changes (no-value rows instead of none). (c) An absent member in an answered count read is 0 (the cube counted nothing for it, as the measured `0` shows). (d) "Changing nothing" is the product's rows and the install-ended record; the run's own start instant and re-recorded configuration are bookkeeping. (e) The change is made through the executor (an applied action's path) on an expired lot, the remove-expired-stock row shape. (f) `--repeat` is its own case, not part of `--on-time`, whose stacks run nothing after the install. (g) `DimensionName` stays `supplier`, so the reads and their tests keep their names. (h) E8 finding 9's basket and Superset places and R-4's price path are recorded under `deferred:`.
3. **Architecture decisions:** AD-4 (one rule for every share's members), AD-5 (own cube, built in every recompute), AD-8 (tests write product rows through the data API, the executor for the action), AD-12 (the compare rule, pinned), AD-14 (contract unchanged), AD-21 (task-check keys from `expected/`; check (b) unchanged), AD-22 (tier 2 class, tier 2 HTTP script, install-tier case), AD-23 (`OCUDOCKET_STEPS=1` on a stack); Conventions "Shares from raw KPIs" and "Task check rows". None contradicted. Recommendation to the lead (Rule 20): a Conventions row "A KPI's expanded read is keyed by its labels, so a declaration whose rows meet the owner's file expands over a level whose member names are the keys" (run `ci/tests/addendum.test.sh` before committing it).
4. **Integration and linkage.** No new service (Rule 1 does not apply); `MemberName` extends `KpiDeclaration`, consumed in this story by `OnTimeKpi` through the Kpi area's tile and task check 1 (first AC, over HTTP). Consumes: Story 2.1 (installer, figures), 4.1 (`Kpis.Read`, `KpiDeclaration`), 5.1 and 5.2 (`OnTimeKpi`, task check 1), 8.3 (the pivot), 10.1 (executor). Consumed-by: Epics 12 to 15 (any share KPI with a dimension).
5. **Extend, don't copy (Rule 2).** `OnTimeMembersTest` follows `OnTimeRecomputeTest`; the helper follows `ExecutorTest.Make` over `DataApi`; the display name reuses `BI.OnTime.SupplierName`; `repeat.sh` follows `on-time.sh` and reuses `table_state`/`session_lines`.
6. **Ledger.** Inbox empty. **Footprint extensions to report:** `src/OcuDocket/BI/OnTime.cls`, `src/OcuDocket/Ops/{KpiDeclaration,OnTimeKpi}.cls`, `src/OcuDocket/Test/{BI,Api}/*`, `ci/install-tier*`, `ci/tier2/on-time.test.sh`, `ci/tests/{install-tier-cli,package-files}.test.sh`, `.github/workflows/ci.yml`, `addendum.md`. None contended.

## Verification

Setup (each call exports `TMPDIR` = the session scratchpad; never slot B for tests). Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-108-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`. Class call (S stack, C class): `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC`; expected: every method passes and the count equals the class's `Test` methods.

**Commands:**
- (loop) `bash ci/tests/install-tier-cli.test.sh && bash ci/tests/package-files.test.sh && bash ci/tests/addendum.test.sh && bash ci/static-checks.sh && python3 -I ci/signature.py check` -- expected: PASS.
- (loop) Slot B compile only: `iris_server_info` (`ocudocket-slot-b`, 2026.1, web 52861), then `iris_doc_load`/`iris_doc_compile` (namespace `SC`) of each changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name s108 --from "$D" > "$TMPDIR/s108.log" 2>&1; echo rc=$?` -- expected: rc=0 (step 0, CI's tier 2 shape).
- (loop) On s108, one class per call: `OcuDocket.Test.BI.OnTimeMembersTest`, `OcuDocket.Test.Api.OnTimeCheckTest`, `OcuDocket.Test.Api.OnTimeCheckQaTest`, `OcuDocket.Test.BI.OnTimeTest`, `OcuDocket.Test.BI.OnTimeRecomputeTest`, `OcuDocket.Test.BI.DashboardsTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.Product.KpisTest` -- expected: all pass.
- (loop) `OCD_TIER_STACK=s108 OCD_TIER_URL=<url from s108.log> OCD_TIER_ROOT="$(git rev-parse --show-toplevel)" bash ci/tier2/on-time.test.sh` -- expected: `on_time_fails=0`; then `bash ci/stack.sh down --name s108`.
- (loop) `bash ci/install-tier.sh --tree "$D" --repeat > "$TMPDIR/repeat.log" 2>&1; echo rc=$?` -- expected: rc=0, no FAIL line, `repeat_seconds=` recorded for the timeout.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then `[n-z]*` -- expected: no RED line.

Mutations (Rule 19; each applied, observed red, reverted so the tree is byte-identical, on s108 or on a mutated copy of the release tree):
- mutation: `OnTimeKpi.DimensionLevel` back to `[Supplier].[H1].[Supplier]` (KPI definitions removed so the test setup re-defines them) -> `OnTimeMembersTest` (`TestCheckRowsGivesEachSupplierItsOwnKey`, `TestTaskCheckOneServesTheEightRowsInTheKpiArea`)
- mutation: `KpiDeclaration.Members` driven by the count's members (no rows when the count has no value) -> `OnTimeCheckTest.TestAMemberMissingFromTheCountReadCountsZero` and `KpiAreaTest.TestAKpiThatTheProductHasNoValueForNeverReachesTheAnswerAsARawError`
- mutation: `OnTimeKpi.CheckRows` keyed by `Slug(member.label)` -> `OnTimeCheckTest.TestTwoMembersWithOneNameKeepTheirOwnKeys` (and `TestCheckRowsGivesOneRowForEachSupplierAndNoRowForTheKpi`)
- mutation: `Figures.CompareFigures` returns OK when `InstallEnded()` is set (mutated copy of the release tree, built on the case's stack) -> `--repeat` rows "the repeat install stops with the figure message", "the stop ends with the clean-instance sentence" and "InstallEnded() is unchanged"
- mutation: `OnTimeKpi.CheckRows` keying an empty member key as `on-time.` (the empty-key branch dropped; loaded on s108, then the real class loaded again) -> `OnTimeCheckTest.TestAMemberWithAnEmptyKeyHasNoKeyAndNoExpectedValue`
- mutation: `--repeat` with the executor call replaced by a no-op (mutated copy of `ci/`) -> `--repeat` rows "the executor applied the plan", "the repeat install stops with the figure message" and "the lot still holds 0"

- (QA) mutation: `OnTimeKpi.MemberName` answers the key (a uid shown as the row's name), loaded on stack q108 -> `OnTimeMembersTest.TestCheckRowsGivesEachSupplierItsOwnKey` and `TestTaskCheckOneServesTheEightRowsInTheKpiArea` (every row's name asserted)
- (QA) mutation: `KpiDeclaration.Members` takes a share's total from the count (`Set whole = count`), loaded on q108 -> `OnTimeCheckTest.TestAMemberMissingFromTheCountReadCountsZero`, `TestARowWhoseCountDiffersIsMarkedDiffersAndChangedAfterAnAction`, `TestARowWhoseShareDiffersAlsoDiffers`, `TestCheckRowsGivesOneRowForEachSupplierAndNoRowForTheKpi`
- (QA) runs on q108 and the `--on-time` stacks (all torn down): `OnTimeCheckQaTest` (6 of 6), `OnTimeRecomputeTest` (4 of 4), `ci/install-tier.sh --on-time` rc=0 (160 s). No test file added: every AC and matrix row already has a pin with a red line.

- (CR) mutation: `OnTimeKpi.MemberName` answers the key (a uid shown as the row's name), loaded on review stack c108 -> `OnTimeTest.TestTheTileHasItsFixedWordsAndOneRowForEachSupplierWithTheEnginesFigures` (rows 0 to 5 "is <name>, in uid order"): the second criterion, the six suppliers as before
- (CR) mutation: `OnTimeKpi.CheckRows` keys a row named as SUP-0002 by SUP-0002 (the old name match), on c108 -> `OnTimeMembersTest.TestTaskCheckOneServesTheEightRowsInTheKpiArea` ("row 6 has no README value", "row 6 is marked differs") and, over HTTP, `ci/tier2/on-time.test.sh` tier 2 mode "task check 1 gives the six suppliers their README values ..." (`on_time_fails=1`; every row of the block from before this review stayed green)
- (CR) mutation: `KpiDeclaration.Members` looks a share's totals up by the shown name (the old merge: the last member of a name wins), on c108 -> `ci/tier2/on-time.test.sh` tier 2 mode "the six suppliers' tile rows ... are as they were before the extra suppliers" and the README-values row (`on_time_fails=2`)
- (CR) runs (each stack torn down): on c108, `OnTimeTest` 10, `OnTimeMembersTest` 3, `OnTimeCheckTest` 10, `KpiAreaTest` 19, `ci/tier2/on-time.test.sh` tier 2 mode `on_time_fails=0`, all after the review patches where they apply; `ci/install-tier.sh --repeat` on a release tree of the patched working tree rc=0, `repeat_seconds=73`; `install-tier-cli`, `package-files`, `static-checks`, `signature`, `test_dashboards_source` green. Measured on c108: with `DimensionLevel` set back to `[Supplier]`, `RunDeclarations` PUT that level and the labels became names; set to `[SupplierKey]` again, it PUT it back and the labels were uids.

Shared surfaces: the on-time cube's dimensions and the KPI definitions' `cubeDimension` (`OnTimeTest` pins); the supplier and shipment tables during `OnTimeMembersTest` and the tier 2 script (removed after); the expanded read's labels (uids now; `DashboardsTest`, `OnTimeCheckTest`, `OnTimeTest`); `KpiAreaTest`'s no-value rows; `install-tier.sh`'s case list and usage; `install-probes`' steps and timeout. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The on-time KPI now expands over a new `SupplierKey` level (member name = supplier uid), takes a share's rows from its total's members keyed by that label and shows each row by the supplier's name, so two suppliers with one name keep their own counts and keys and a supplier with none on time is listed. A new install-tier case `--repeat` pins that a repeat install over a lot an executor plan changed stops with the plain figure message and changes nothing; the installer needed no code change.

**Files changed.**
- `src/OcuDocket/BI/OnTime.cls` - the `SupplierKey` dimension; the `Supplier` level stays for the dashboard.
- `src/OcuDocket/Ops/KpiDeclaration.cls` - `MemberName`, `ReadOf`, `Members` rows by key from the total's members; `CheckRows` keyed by `member.key`.
- `src/OcuDocket/Ops/OnTimeKpi.cls` - `DimensionLevel` over `SupplierKey`, `MemberName` by supplier name, `CheckRows` key from the uid, `UidOf` removed.
- `src/OcuDocket/Test/BI/OnTimeMembers.cls`, `OnTimeMembersTest.cls` - new helper and tier 2 class.
- `src/OcuDocket/Test/Api/OnTimeCheckTest.cls`, `KpiAreaTest.cls`, `Test/BI/OnTimeTest.cls`, `DashboardsTest.cls` - uid labels; new missing-member, unknown-key, empty-key and two-names tests; no-value rows.
- `ci/tier2/on-time.test.sh` - the extra suppliers over HTTP (tier 2 mode), removed in the exit trap with a FAIL line when removal fails.
- `ci/install-tier/repeat.sh`, `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh` - the `--repeat` case and its pins.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` - an `install-probes` step for `--repeat`; `timeout-minutes` 85 to 90 (69 s locally, twice that rounded up to 5 minutes).
- `python/tests/test_dashboards_source.py` - the on-time pivot keeps the named level (footprint extension).
- `addendum.md` - row E-141 (E-135 at commit; renumbered after Epic 7's rows at the 2026-12-06 integrate-forward).

**Footprint extensions (none contended):** `BI/OnTime.cls`, `Ops/{KpiDeclaration,OnTimeKpi}.cls`, `Test/{BI,Api}/*`, `ci/install-tier*`, `ci/tier2/on-time.test.sh`, `ci/tests/{install-tier-cli,package-files}.test.sh`, `.github/workflows/ci.yml`, `addendum.md`, `python/tests/test_dashboards_source.py`.

**Review.** Four layers, 25 findings: patched 8 (one medium: the empty-key branch had no test; seven low), deferred 0 new items, rejected 17 with their reasons in the Review Triage Log (4 false, 2 maybe-false rejected as low if true, 11 low). The two `deferred:` items from planning stand. Follow-up review: not recommended (one medium patched, no high).

**Verification.** Cheap loop (install-tier-cli, package-files, addendum, static-checks, signature): green after the patches. Slot B: compile only, clean. On throwaway stacks `s108` (torn down): `OnTimeMembersTest` (3), `OnTimeCheckTest` (10), `KpiAreaTest` (19), `OnTimeTest` (10) pass after the patches; the earlier pass by the implementation run also covered `OnTimeCheckQaTest`, `OnTimeRecomputeTest`, `DashboardsTest`, `KpisTest`; `ci/tier2/on-time.test.sh` `on_time_fails=0` (tier 2 mode) and in fresh mode in the earlier pass; `ci/install-tier.sh --repeat` rc=0, `repeat_seconds=69` (earlier pass; `repeat.sh` unchanged since); `ci/tier.sh 2` rc=0 (64 classes, 560 methods, 11 scripts); the `ci/tests` `[a-m]` and `[n-z]` sweeps show no RED. Mutations: six recorded under `## Verification`.

**Residual risks.** `ci/install-tier.sh --on-time` (the browser spec) was not run; the tile's `rows[].name` is still the supplier name. A supplier with only open shipments has an unmeasured row (maybe-false, low). The dashboard pivot with two suppliers of one name was not read (unchanged by the Boundaries). A Conventions row for the KPI members by key is recommended to the lead (Design Notes 3).
