---
title: 'Story 10.0: Epic 9 deferred cleanup (the candidate detail, the warehouse cubes, the plug-in pairing and the figure scan)'
type: 'chore'
created: '2026-12-05'
status: 'done'
baseline_revision: 'ba77394e6b6dc8a7209b9e5f73cbc16f140d96c0'
baseline_commit: 'ba77394e6b6dc8a7209b9e5f73cbc16f140d96c0'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `OcuCandidate.detail` still accepts free text in its stored parts, no test writes a real item at the measured length and one over it, and the writer itself has no stated refusal of an over-length value (owner condition U-81, DW-286). The test named for "the install builds the four warehouse cubes through the recompute" cannot fail (Epic 8 retrospective A-1, finding 1). The remaining Story 10.0 items (E9 A-3, E9 A-5, E5 A-2, E2 A-8) are planned here or in a sibling as the plan decides.

**Lead amendment 2026-12-06 (orchestrator correction):** DW-287 (a failed cube build stops warning candidates in `Recompute.Apply`, U-92) is MOVED to Epic 7 and is not this story's. `src/OcuDocket/Flow/Recompute.cls` is now contended (Epic 7 changed it for DW-243) and must not be edited. With DW-287 gone, re-balance the split: the plan may keep Sibling A's tier 1 items (E9 A-3, E9 A-5) in Story 10.0 so that only one sibling (E5 A-2, E2 A-8) remains.

**Approach:** Refuse text in every stored part of an item and add a declared-length check to the candidate writer; replace the vacuous warehouse-cube test with a tier 2 test of the real recompute path (sent through the gate; the recompute's code is not changed) plus tier 1 seam pins; and, as the re-planned split decides, the tier 1 plug-in pairing and figure-scan items.

## Boundaries & Constraints

**Always:** The detail of a stored item holds only catalog keys, option ids, labels, booleans, null and the typed values `money`, `number`, `count`, `date` and `at`; `text` stays allowed only in row cells, which are never stored. An over-length value is refused before any write, with a cause naming the uid, the attribute and both lengths, never cut. Every test added or changed creates and removes what it asserts on, and leaves every cube built. ObjectScript follows the pre-write checklist; author non-ASCII only as escapes (Rule 14).

**Never:** Edit a contended path: `Flow/Recompute.cls` (DW-287 and DW-243 are Epic 7's), `Flow/Changes.cls`, `Command.cls`, `Feed.cls`, `Outcome.cls`, `Reconcile.cls`, `Reconciler.cls`, `Weather.cls`, `Api/Feeds*`, `Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`, `web/**`. Change the recompute's order, its cube loop or its lock retries. Skip one plug-in's candidates on an error (the writer would withdraw that kind's open records, AD-27). Run a tier 2 or tier 3 test on the dev slot. Plan E5 A-2 or E2 A-8 here: they are Story 10.8's (Design Notes 1).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Detail at the limit (DW-286) | An item padded with keys and numbers to exactly 32000 characters | Written; the record's detail reads back by SQL equal and 32000 long | none |
| Detail one over | The same item at 32001 | `items:fields` refuses it: "the candidate <uid>: its detail is 32001 characters, and the most is 32000"; no record | Recompute error, nothing written |
| Raw over-length value at the writer | A candidate whose `detail` string is 32001 long handed to `CandidateWriter.Write` | Refused before any write, naming uid, `detail`, 32001 and 32000; no record of the batch written | Status error |
| Free text in a stored part | `text` in `params`, `facts[].params`, `options[].params`, an effect's `before`/`after`, or a `weeks` cell | Breach naming the field and "text" | ValueError, then PluginError naming the module |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Recompute.cls` -- READ ONLY (contended, Epic 7). `Apply` L38-62 calls `BuildOwnCubes` = `BuildCubes(0)` L93-108 (every loaded `CubeDeclaration` with `OverCandidates` 0, in class order). The warehouse test drives it through the gate only.
- `src/OcuDocket/Flow/CandidateWriter.cls` -- `Write` L19 (group errors "found before any write"); `WorkObject` L96 reads the head object's `Attributes()` (each has `maxLength`); `Apply` L204 does the writes.
- `src/OcuDocket/Ops/OcuCandidateObject.cls` L36-37 -- `detail` String maxLength 32000 (measured; spine Conventions row "Items of step 2a").
- `python/ocudocket/items.py` -- module docstring L20-30 (L24 states `"343457.50"`, an engine figure; L26 lists `{"text": ...}` as any V); `DETAIL_LENGTH` L50; `_Check.parameters` L247-256 (allows `text`), effect kinds L315, `weeks` cells ~L344, row cells ~L371 (keep `text`); `fields` ~L421-434.
- `python/tests/test_items.py` -- fixture L46 (`items.text("Gingerbread")` in a fact's params); ~L341-345 assert text allowed in an effect, a week cell and a parameter (flip); ~L419-431 length tests pad with `text` (re-pad).
- `src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls` -- steps "0 1 2a" L37; `TestTheDetailRoundTripsAtItsLengthThroughTheDataApiAndSql` L214-234 (sibling of the new item test). `Test/Product/CandidateKpiFixture.cls` `DetailOf` ~L332 calls `ocudocket.items:fields` through the bridge.
- `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls` -- the model for the warehouse test: install guard and steps "0 1" + `RunDeclarations` L19-34, `OnAfterAllTests` rebuild through the gate L36-50, `RebuildOnce` L70-80. `Test/Flow/RecomputeTest.cls` `Facts(cubeClass)` L364 (reuse; read only).
- `src/OcuDocket/Test/BI/InventoryTest.cls` -- L244-256 the vacuous test (remove); "install-time command" comments L6, L245, L302; `Test/BI/SalesAndShipmentsTest.cls` L17 likewise. Source tables: `BI/Inventory.cls` (`SC.Data.ProductInventory`, buildRestriction quantity > 0, counted at `InventoryTest` ~L75), `BI/SalesOrders.cls`, `BI/SalesLines.cls`, `BI/SupplyShipments.cls`; read each cube's XData for a buildRestriction before counting.
- `src/OcuDocket/Ops/{Inventory,SalesOrders,SalesLines,SupplyShipments}Cube.cls` -- `Step = "1"`, `CubeClass`; `OverCandidates` inherited 0 from `Ops/CubeDeclaration.cls`.
- `ci/signature.py` -- `members(...)` selector; `declaration-types` L230 loops one seam over several files (the pattern for one `warehouse-cubes` seam); `ci/seams.txt`; `ci/tests/signature.test.sh` L15-17 and L70 assert "36 seams", one mutant per seam.
- `ci/steps.py` -- `RULES` L124-130 (five rules), `CLASS_LINE` L34 (column-0 class lines only, so XData fixtures are skipped), `STEP_PARAMETER` L36, `rule_python` L55 (plug-in module filter). Plug-in id = module name with `_` as `-` (`python/ocudocket/plugins.py` `_check`). `kinds/` and `jobs/` hold only `__init__.py` today.
- `ci/tests/steps.test.sh` -- L36 asserts 5 PASS lines; L80 `allowed "a plug-in of every step"` writes `kinds/zz_p<n>.py` with no declaration (it would fail the new rule); `mutant`/`allowed` helpers L40-66.
- `src/OcuDocket/Ops/CandidateKpiDeclaration.cls` -- the abstract base a kind or job subclasses with `Step` and `KindId`; `Flow/Reconciler.cls` `Pending` L16-26 counts every head object's open unlisted rows (F-4; read only).
- `python/tests/test_reference_figures.py` -- `PART_ID` L43; `EXAMPLES` L58-83; `stated_figures` L86-130 skips step 2a names outside `need.`/`supply.` (L100); part rule L270-288 reads only the step 1 owner and uses `fullmatch` (step 2a's `supply.short.parts` / `supply.covered.parts` are space-separated lists); L290-300 asserts `decision-order.*` is NOT watched (flip).
- `expected/supplied/2026-12-11/step-2a-engine.json` -- `decision-order.<kind>.deadline` / `.money-at-risk` L3-13 (five kinds); parts L83-84. Measured: the expected files name every stocked part except PART003, PART015, PART016; PART003 has a shippable lot on 2026-12-11.
- `contract/decisions.json` -- decision objects (`uid` `<kind>__<subject>`, optional `kind`, `deadline`, `moneyAtRisk.{text,value}`) in examples whose `asOf` is 2026-12-11 (e.g. L66-87, L186-198, L298-310, L430-442). Files stating a decision-order money at risk today: `contract/decisions.json`, `contract/settings.json`, `python/ocudocket/items.py`, `python/tests/test_items.py`, `Test/Flow/ShapeTest.cls`, `Test/Product/CandidateKpiFixture.cls`, `Test/Text/FormatterTest.cls`, `Test/Text/RendererTest.cls`, `Text/Formatter.cls`.
- `contract/lots.json` L20, L47 and `ci/tier2/step-one.test.sh` L32 -- the `PART002` example (a covered part of step 2a).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/CandidateWriter.cls` -- DW-286: in `WorkObject`, before any write, refuse a candidate whose string value is longer than its attribute's declared `maxLength`, with an error naming the uid, the attribute and both lengths; update the `Write` doc.
- `python/ocudocket/items.py` -- DW-286: drop `text` from the typed kinds of `parameters`, the effect `before`/`after` and `weeks` cells; keep it for row cells; update the docstrings (module, `fields`). E9 A-5: replace the docstring's `"343457.50"` with a money string that is no figure of an expected file.
- `python/tests/test_items.py` -- DW-286 (matrix rows 2 and 4): replace the L46 text parameter with a key or a number; turn the text-allowed assertions into one breach test per stored part (params, fact params, option params, effect before, effect after, weeks cell) and keep a row-cell `text` accepted; re-pad the two length tests with keys or numbers, one exactly `DETAIL_LENGTH` and one over, the over one asserting uid, "its detail is" and both lengths. Search `python/tests` and `src/OcuDocket/Test` for `items.text` / `"text"` in stored parts and update them.
- `src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls` -- DW-286 (matrix rows 1-3): add a test that builds through the bridge (`CandidateKpiFixture.DetailOf` or the same call) a test-kind item whose detail is exactly 32000, writes it with `CandidateWriter.Write`, and reads the detail back whole by SQL; builds it one over and asserts the bridge's refusal and no record; hands the writer a raw 32001 `detail` and asserts the stated refusal and no record. It deletes its records.
- `src/OcuDocket/Test/BI/WarehouseCubesRecomputeTest.cls` (new) -- E8 A-1: modeled on `OnTimeRecomputeTest`: install guard, steps "0 1" and `RunDeclarations`; kill the four warehouse cubes, send one `OcuDocket.Flow.Recompute` through the gate (`Gate.Send`, 120 s), assert outcome applied and each cube's fact count (`RecomputeTest.Facts`) equal to its source rows (honoring each cube's buildRestriction); assert each declaration is loaded with step 1 on, `OverCandidates` 0 and its `CubeClass`'s cube name. `OnAfterAllTests` rebuilds any empty cube through the gate and restores the steps.
- `src/OcuDocket/Test/BI/InventoryTest.cls`, `src/OcuDocket/Test/BI/SalesAndShipmentsTest.cls` -- E8 A-1: remove `TestTheInstallBuildsTheCubesOnceThroughTheRecompute`; correct the comments (InventoryTest L6, L302; SalesAndShipmentsTest L17) to say every recompute builds the cubes (`Recompute.BuildOwnCubes`) and `BI.BuildCubes.Build` is the one-cube build tests call.
- `src/OcuDocket/Ops/{Inventory,SalesOrders,SalesLines,SupplyShipments}Cube.cls` -- E8 A-1: state `Parameter OverCandidates = 0;` explicitly (the inherited value), so the seam pins a real line.
- `ci/signature.py`, `ci/seams.txt`, `ci/tests/signature.test.sh` -- E8 A-1: one seam `warehouse-cubes` over the four files with `members("Class", "Step", "CubeClass", "OverCandidates")` and its baseline lines; the test's seam count becomes 37, with one mutant (a declaration's `OverCandidates` set to 1, FAIL naming the seam and file).
- `ci/steps.py` -- E9 A-3: a sixth rule "plug-in pairing": every module of `python/ocudocket/{kinds,jobs}/` (not starting with `_`) has exactly one non-abstract class under `src/` that extends `OcuDocket.Ops.CandidateKpiDeclaration` with `Parameter KindId` equal to the plug-in id and a `Step` equal to the module's `STEP`; a FAIL names the plug-in (and both classes when two). Update the module docstring. `Flow/Reconciler.cls` is not edited.
- `ci/tests/steps.test.sh` -- E9 A-3: six PASS lines; mutants for a kind with no declaration, a job with no declaration, a declaration whose `KindId` differs, one whose `Step` differs, and two declarations of one kind, each a FAIL with "(plug-in pairing)" and the plug-in id; allowed: a kind and a job each with its declaration; make the existing "a plug-in of every step" case write a matching declaration per plug-in; update the header.
- `python/tests/test_reference_figures.py` -- E9 A-5: (F-3) move the part rule into a function over both owners' files that finds every `PART_ID` in a string value (`findall`), and add a probe test where a contract names a part only a step 2a list names; (F-9) watch `decision-order.<kind>.money-at-risk` in `stated_figures` (no other `decision-order.*` name), add the (path, name) entries the scan then reports to `EXAMPLES` for the listed files, and flip L290-300 into a test that a stated money at risk is found; add a function and test that every decision object of `contract/*.json` under an example whose `asOf` is a date of `DATES` has `deadline` and `moneyAtRisk.value` equal to that date's `decision-order.<kind>.deadline` and `.money-at-risk` (kind = `uid` before `__`), plus a probe test where a changed value in a copied contract yields a message naming the file, the uid and the figure.
- `contract/lots.json`, `ci/tier2/step-one.test.sh` -- E9 A-5: move the `PART002` example (L20, L47; step-one L32) to `PART003`, a stocked part no expected file names.

**Acceptance Criteria:**
- Given a stored part of an item holding `text`, when `items.fields` runs, then it raises a breach naming the field; and given an item at exactly 32000 characters of detail written through `CandidateWriter.Write` on a stack, then its detail reads back whole, while the same item at 32001 and a raw 32001 value handed to the writer are refused with a stated cause naming the uid and both lengths and leave no record (DW-286, U-81).
- Given step 1 on and the four warehouse cubes killed, when one Recompute goes through the gate, then it ends applied and each cube holds one fact per source row; and given a declaration whose `Step`, `CubeClass` or `OverCandidates` changed, when `ci/signature.py check` runs, then it fails naming the seam (E8 A-1).
- Given a `kinds` or `jobs` plug-in with no `CandidateKpiDeclaration` of its id and step, when `ci/steps.py check` (and so `ci/static-checks.sh`) runs, then it exits 1 with a FAIL line naming the plug-in; with its declaration it passes (E9 A-3, F-4).
- Given a contract file naming a part that only a step 2a expected file names, or a contract decision whose deadline or money at risk differs from `decision-order.<kind>.*`, or a source line stating a money at risk outside `EXAMPLES`, when `python/tests/test_reference_figures.py` runs, then a test fails naming the file; on the repository all its tests pass (E9 A-5, F-3, F-9).

### Review Findings

Code review 2026-12-05 (follow-up review, full mode; four layers: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor). 28 raw findings, 10 entries after grouping: high 0, medium 1, low 9. Each entry gives severity, fix-risk, footprint and spec-status.

- [x] [Review][Patch] The pairing rule copies `rule_python`'s module filter and STEP reading and `rule_declared`'s parent parsing instead of reusing them, as Design Notes 7 says it does. The two rules can then disagree on what a plug-in is or which STEP it has (Rule 2; medium, fix-risk low: tier 1, covered by `steps.test.sh`; in-story; clear) [ci/steps.py:132] -- fixed: `plug_in_modules`, `step_nodes` and `parents_of` are now shared by `rule_python`, `rule_declared`, `plug_in_step`, `declarations_of_kinds` and `rule_pairing`
- [x] [Review][Patch] `WarehouseCubesRecomputeTest.Holds` is a verbatim copy of the public `OnTimeRecomputeTest.Holds` (Rule 2, weak reason "follows the model"; low, fix-risk low; in-story; clear) [src/OcuDocket/Test/BI/WarehouseCubesRecomputeTest.cls:64] -- fixed: the copy is removed and the class calls `OcuDocket.Test.BI.OnTimeRecomputeTest.Holds`
- [x] [Review][Patch] The stack test's bridge refusal at 32001 does not assert the uid that AC1 and matrix row 2 name (low, fix-risk low; in-story; clear) [src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls:273] -- fixed: it asserts "the candidate zz-test-decision__all: its detail is 32001 characters, and the most is 32000"
- [x] [Review][Patch] The over-length `cause` probe checks `"17"` and `"16"` with separate `$Find` calls instead of the stated phrase and the declared `maxLength` (low, fix-risk low; in-story; clear) [src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls:292] -- fixed: both writer refusals (`detail` and `cause`) assert the whole stated sentence, worked from the declared maxLength; the `detail` refusal's separate `$Find` checks had the same gap (a swap of the two lengths stayed green)
- [x] [Review][Patch] Two `items.py` docstrings are stale. The module docstring still lists "a text such as "9:30"" as a parameter the renderer refuses, and `fields` says "a text of more than DETAIL_LENGTH characters" where it means the detail (low, fix-risk low; in-story; clear) [python/ocudocket/items.py:33] -- fixed: the renderer refuses a parameter that holds an instant; `fields` names "a detail of more than DETAIL_LENGTH characters"
- [x] [Review][Patch] The four new `Parameter OverCandidates = 0;` lines leave out the `As BOOLEAN` that `CubeDeclaration`, `OcuCandidateCube` and `OcuHumidPeriodCube` state, and the `warehouse-cubes` seam pins the untyped form (low, fix-risk low; in-story; clear) [src/OcuDocket/Ops/InventoryCube.cls:10] -- fixed: `Parameter OverCandidates As BOOLEAN = 0;` in the four declarations, `ci/seams.txt` and the signature mutant
- [x] [Review][Patch] `pairing()` in `steps.test.sh` ignores whether its setup command succeeded. The other-KindId, other-Step, two-declarations and abstract cases would stay green on a broken setup (the same "has no class" FAIL), the reason text is not asserted, and the header does not list the abstract case (low, fix-risk low; in-story; clear) [ci/tests/steps.test.sh:109] -- fixed: `pairing()` fails a setup that fails, each case asserts its own reason text, and the header lists the abstract case
- [x] [Review][Patch] `CandidateKpiDeclaration` is not among the bases of `rule_declared`, so a concrete candidate declaration with no Step passes all six rules. It is never loaded (an empty Step is off), and the pairing rule catches it only when a plug-in exists. The gap predates this story; the fix is mechanical (low, fix-risk low; in-story file; clear) [ci/steps.py:38] -- fixed: `CandidateKpiDeclaration` is in `BASES`; mutant "a concrete candidate declaration declares no Step" added
- [x] [Review][Patch] The probe line `when = <decision-order.stop-buying.deadline>` cannot be reported under any filter, because a date-shaped string is never watched, so it adds nothing to the test (Rule 19; low, fix-risk low; in-story; clear) [python/tests/test_reference_figures.py:424] -- fixed: the line is removed; the `kind` line pins "no other decision-order figure"
- [x] [Review][Defer] The contract tie does not compare `moneyAtRisk.text` (or `deadlineText`), so display text can drift from its value unnoticed [python/tests/test_reference_figures.py:91]. Deferred as spec-bound: Design Notes 3(g) limits the tie to `deadline` and `moneyAtRisk.value`. Ledger DW-317 `by-design` (low, fix-risk low; in-story; spec-bound).

Rejected (verdict and reason):
- false: the "no record" check after the bridge refusal was dropped (Acceptance Auditor). `DetailOf` only calls `ocudocket.items:fields` and never writes, so no record can exist, and the removed assertion could not fail (Rule 19).
- false: the writer does not length-check `kind` and `subject` (Acceptance Auditor). `plugins._check` caps the kind at 32 (its maxLength) and `candidates.uid` caps the uid at 50, so a subject is at most 47 characters, under 48.
- low: limits include head attributes, so an over-long `fields.cause` is refused though `candidates.match` drops head names (Blind Hunter, Edge Case Hunter). Production cannot reach it, because `plugins.detect` refuses any head field other than subject. Design Notes 3(c) says "every attribute", and a fix adds a branch and needs a new genericity probe (`detail` is OcuCandidate's only non-head attribute).
- low: a non-string value is not measured (Edge Case Hunter). The fields of kinds and jobs are the one string `detail`; a fix adds a branch.
- false: `<MAXSTRING>` on a huge field (Edge Case Hunter). `items.fields` caps the detail at 32000 before the writer sees it.
- low: `OnAfterAllTests` neither checks the repair Send nor uses a Try (Edge Case Hunter, two findings). The class is already red when its own recompute fails, the stack is a throwaway, and the shape is `OnTimeRecomputeTest`'s; a fix adds branches.
- false: a reconciler timer tick races the cube builds (Edge Case Hunter). The reconciler builds only the cubes over candidate records (AD-7), never a warehouse cube.
- false: a SQL failure makes the "no record" assertions pass (Edge Case Hunter). The test's last assertion reads the same table with the same `SqlRow` and fails then.
- low: another live record of the test kind would be withdrawn (Edge Case Hunter). That needs another test's failed teardown, since every user of the kind deletes its records, and the created record is verified by SQL independently.
- low: a short-name `Extends` or an abstract intermediate gives a false pairing FAIL (Edge Case Hunter). No class under `src/` uses either, and the FAIL is loud.
- maybe-false: an unquoted `KindId` is not seen (Edge Case Hunter). It is not established that an unquoted hyphenated id compiles. To settle it, compile `Parameter KindId = zzkind;` on the slot and read `$Parameter`. It would be low at most.
- low: a non-decision object with a uid and a deadline under a dated `asOf` gives false problems (Edge Case Hunter). That would be a loud tier 1 failure on a future contract change; a fix adds a condition.
- false: `96134` in `Formatter.cls`, `FormatterTest` and `RendererTest` is newly tied to the dataset (Blind Hunter). Before this story, those paths were already allow-listed for the same number as `supply.saves.0.value`.
- false: there is no step-1-off case for the warehouse cubes (Blind Hunter). `OnTimeRecomputeTest.TestARecomputeWithStepOneOffBuildsNoOnTimeCube` pins the same `BuildOwnCubes` loop, and this class pins the declarations' step gating.
- false: `Count` repeats `OnTimeTest.Count` (Blind Hunter). It is a generic count over the four cubes' source SQL, not that helper.

## Spec Change Log

- 2026-12-06 (lead, spec gate): the Never line names only E5 A-2 and E2 A-8, which move to Story 10.8 ("Epic 9 deferred cleanup, part 2"), inserted in epics.md. Spine Conventions row "Items of step 2a" amended (Rule 20): `text` in row cells only.
- 2026-12-06 (lead, before implement): DW-287 moved to Epic 7 by the orchestrator; `Flow/Recompute.cls` became contended. DW-287's intent, matrix rows and tasks removed; status reset to draft for a re-plan that re-balances the split (Design Notes 1).

## Review Triage Log

### 2026-12-06 -- Review pass
- verdicts: 38 findings (Blind Hunter 9, Edge Case Hunter 15, Verification Gap 14; the Intent Alignment report is descriptive) -- high 0, medium 2, low 34, false 2, maybe-false 0; rows below group findings that share a root cause
- findings:
  - `[low]` `[patch]` comments in InventoryTest and SalesAndShipmentsTest said every recompute calls `BI.BuildCubes.Build`; the recompute calls `Product.Cubes.Build` (Blind Hunter 1) -- comments corrected to name both builds
  - `[low]` `[reject]` install-coverage test removed with no replacement (Blind Hunter 2, Edge Case 15, Intent Alignment B3) -- the spec's task removes it (E8 A-1: it could not fail); the install's command list is not this story's claim; by-design
  - `[medium]` `[patch]` writer test put the over-length candidate first, so a per-candidate check at write time would also pass (Blind Hunter 3, Verification Gap 1) -- batch reordered, the valid candidate first, and "nor has the valid candidate that comes first" asserted
  - `[low]` `[reject]` pairing rule sees only direct subclasses, first KindId in the file, test-fixture declarations count, non-literal step silent (Blind Hunter 4 and 5, Edge Case 1 to 4, Verification Gap 5 and others) -- no intermediate declaration class exists, one class per file is the repo convention, the rule's FAIL is stated in the spec for test declarations (decision e); theoretical, fix adds branches
  - `[low]` `[reject]` pairing tests lack cases for an abstract declaration, a jobs plug-in with two declarations, a non-literal STEP, the id/KindId hyphen form (Blind Hunter 5, Verification Gap 5) -- each branch is shared with a covered mutant; not worth a story
  - `[low]` `[reject]` warehouse seam hard-codes four cubes and one mutant for three lines (Blind Hunter 6) -- the four cubes are the spec's footprint; the Step and CubeClass lines are pinned by the same mechanism as the other seams
  - `[low]` `[patch]` part probe raised IndexError when no stocked part is named only by step 2a (Blind Hunter 7, Edge Case 5, Verification Gap) -- an assertion with a message added
  - `[low]` `[reject]` two readers of the contract files in test_reference_figures.py (Blind Hunter 8) -- the readers answer different questions; no named divergence
  - `[low]` `[patch]` `fields` docstring line over 130 characters (Blind Hunter 9) -- reflowed
  - `[false]` `[reject]` UTF-16 against code points may disagree on the length (Blind Hunter 9) -- the stored detail is canonical JSON written with ASCII escapes, so both sides count the same characters
  - `[low]` `[reject]` contract tie compares str with int or differing decimals, asOf outside DATES or with a time, replaces every occurrence, DATES[1] unexercised (Edge Case 6 to 8, Verification Gap) -- the contract files hold one form today and the checks are loud on drift; no example carries the second date
  - `[low]` `[reject]` WarehouseCubesRecomputeTest: restore on a failed setup, check the repair Send, count on SQLCODE below 0 (Edge Case 9 to 11, Verification Gap) -- modeled on OnTimeRecomputeTest, which has the same shape; a failed run is loud and the next run rebuilds
  - `[low]` `[reject]` the `found = 0` assertions read a SQL failure as no row (Edge Case 12) -- SqlRow returns a message and the next assertions read the same table; no named harm
  - `[low]` `[reject]` CheckLengths names the first over-length field only, and skips a non-string value (Edge Case 13 and 14) -- one refusal stops the batch and a plug-in's detail is always a string
  - `[medium]` `[patch]` the writer's generic check over every maxLength was pinned only for detail (Verification Gap 2) -- an over-length `cause` probe added; mutation recorded
  - `[low]` `[patch]` missing mutation lines for the effect, week-cell, row-cell, fields-length, boundary and findall pins (Verification Gap 3 and 4) -- applied and recorded
  - `[low]` `[reject]` PART003 move not asserted by the tier 2 script (Verification Gap 6) -- the script asserts a valid answer; the contract side is pinned; example drift is documentation-grade
  - `[low]` `[patch]` the assertion "and no record of it exists" after DetailOf could not fail (Verification Gap, Rule 19) -- removed
  - `[low]` `[reject]` `OverCandidates` read through `$Parameter` is 0 before the edit too (Verification Gap) -- the seam pins the explicit line, as the spec says
  - `[false]` `[reject]` Intent Alignment: no end-to-end plug-in item over the limit through Recompute -- the bridge refusal and the writer refusal are both pinned; the join adds no code of this story; descriptive only
  - Intent Alignment readings (A1 to C4) and the remaining rows of the Edge Case and Verification Gap lists are the same claims as above, carried under the same verdicts.

## Design Notes

1. **Split (product default 4).** Story 10.0 keeps DW-286 and E8 A-1 (one throwaway stack) and takes E9 A-3 and E9 A-5 (tier 1 only), per the lead amendment. One sibling remains, planned next in this epic before Story 10.1 (all items must hold before the executor writes product rows):
   - **Sibling, "Epic 9 deferred cleanup, part 2: the on-time members and the repeat install" (throwaway stacks):** E5 A-2 (findings 2, 3; E8 finding 9): measure on a `ci/stack.sh` stack what the expanded read returns for a supplier with deliveries and none on time and for two suppliers sharing a name, then make `Ops/KpiDeclaration.Members` take rows from the total's members keyed by member key (today `Product/Kpis.Entries` keeps only `{label, value}`). E2 A-8 (R-4): an install-tier case on a stack installed with `OCUDOCKET_STEPS=1` (with steps "0" a repeat compares nothing, `expected.compare_steps`) that changes one source row, runs `Installer.Install()` again and asserts the plain figure message and unchanged `table_state`; it raises `install-probes`' `timeout-minutes` per DW-121.
2. **Reading of the frozen Never line (decided in-stage).** The Never item "Plan E9 A-3, E9 A-5, E5 A-2 or E2 A-8 here (Design Notes 1)" is read through its own reference and the amendment above it: never plan here an item Design Notes 1 gives to the sibling (E5 A-2, E2 A-8). Recommendation to the lead: reword it at the gate to name only those two.
3. **Decided in-stage.** (a) `at` and `date` are typed values, not free text (fixed patterns, from the engine or the clock). (b) A refused item fails the whole recompute and writes nothing, as any plug-in breach does today (AD-27). (c) The writer's length check is generic over every attribute's declared `maxLength`. (d) The four declarations state `OverCandidates = 0` explicitly; one seam name covers them, as `declaration-types` does. (e) The pairing rule also requires the declaration's `Step` to equal the plug-in's `STEP` and exactly one declaration: a different step or a second declaration leaves the same queued-every-tick gap or raises two issues per record. It checks plug-in to declaration only: a declaration with no plug-in (Story 10.3's test-only kind) is allowed. (f) Only `decision-order.<kind>.money-at-risk` is watched; the other `decision-order.*` figures are kind ids, ranks and dates, which every file names. (g) The contract tie covers `deadline` and `moneyAtRisk.value`; the contract's fact and option figures stay on the allow-list, whose "every entry is used" test already fails when one drifts. (h) `PART003` replaces `PART002` (measured above).
4. **Recompute untouched.** The warehouse test asserts only an applied outcome and fact counts, so it holds under today's `Apply` and under Epic 7's DW-287 change; it needs no edit of `Flow/Recompute.cls`.
5. **Architecture decisions:** AD-2 (plug-ins and declarations found by convention; the pairing rule adds no list), AD-5 (own cubes built in every recompute), AD-6 and AD-27 (candidates, one writer), AD-7 (the reconciler counts head rows a declaration must reconcile), AD-21 (expected files are the one statement of a figure; contract examples tied to them), AD-22 (tiers 1 and 2), AD-28 and the Conventions row "Items of step 2a" (detail as keys and typed values, 32000). No AD is contradicted. Recommendation to the lead (Rule 20): the "Items of step 2a" row can name `text` as a row-cell value only (run `ci/tests/addendum.test.sh`, E9 A-8).
6. **Integration ACs and linkage.** No new service, module or shared component (Rule 1 does not apply). Consumes: Story 3.1 (recompute, candidate writer), 8.1 and 8.2 (the warehouse cubes), 9.1 (contract, expected files), 9.2 (`items.py`, `OcuCandidate`, `CandidateKpiDeclaration`). Consumed-by: Story 10.3 (its test-only kind and job meet the narrowed item interface and the pairing rule), 10.5 and 10.6 (writes through the writer), Epics 12 to 15 (each kind plug-in must ship its declaration).
7. **Extend, don't copy (Rule 2).** The warehouse test follows `OnTimeRecomputeTest` and reuses `RecomputeTest.Facts`; the item test extends `CandidateDeclarationsTest`'s round-trip test and reuses `CandidateKpiFixture.DetailOf`; the length check sits in `WorkObject` beside the existing before-any-write checks; the seam extends `ci/signature.py`'s table; the pairing rule reuses `ci/steps.py`'s `CLASS_LINE`, `STEP_PARAMETER` and `rule_python`'s module filter; the scan changes extend `stated_figures` and `EXAMPLES`.
8. **Ledger.** DW-286 is addressed by the first two tasks and the first AC (its entry reaches this worktree later). DW-287 and DW-243 are Epic 7's.
9. **Footprint extensions to report:** `python/ocudocket/items.py`, `python/tests/test_items.py`, `python/tests/test_reference_figures.py`, `src/OcuDocket/Ops/*Cube.cls` (4), `src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls`, `src/OcuDocket/Test/BI/*`, `ci/signature.py`, `ci/seams.txt`, `ci/steps.py`, `ci/tests/steps.test.sh`, `ci/tests/signature.test.sh`, `ci/tier2/step-one.test.sh`, `contract/lots.json`, and whichever test files lose a stored `text`. None is contended. No browser or install-tier case is added (DW-121 does not apply).

### Story X.0 triage (Epic 9, start of Epic 10; lead, 2026-12-06)

Covers the Epic 9 retrospective (`epic-9-retro-2026-12-06.md`), the unclaimed "next X.0" items of the Epic 5 and Epic 8 retrospectives, Epic 2 A-8 (owned by the Epic 10 lead), the ledger and the open `action_items`.

| Item (DW-n where applicable) | Source | Disposition |
|---|---|---|
| E9 A-3 (F-4): pair kinds/jobs plug-ins with their declaration | retro | own:10-0 |
| E9 A-5 (F-3, F-9): wider figure scan, contract examples tied to expected/ | retro | own:10-0 |
| E9 A-9 (F-13..F-21, F-24, F-25): file the LOWs | retro | terminal:wontfix-accepted (DW-292..DW-296); F-16 routed to 10.6 (DW-307) |
| E9 A-1, A-7 | retro | orchestrator's (not this epic) |
| E9 A-2, A-6 | retro | owned by the stop-buying and order-short-parts epics |
| E9 A-4 (bound reconcile time) | retro | next story that edits Flow/Reconcile.cls (contended to Epic 7) |
| E9 A-8 (DW-280) | retro | process lesson, applied by the lead |
| E8 A-1 (finding 1): warehouse cubes through the recompute | action_items | own:10-0 |
| E8 A-5: file findings 6, 7, 8, 11, 12 and the bi.sh split | action_items | terminal:wontfix-accepted (DW-301..DW-306); finding 10 occurrence on DW-171 |
| E8 A-3, A-4 | action_items | Story 18.10 / owner decision (not this epic) |
| E5 A-1: a compared check with no rows | action_items | resolved-by Story 8.4 (spine Conventions row "Task check rows") |
| E5 A-2 (findings 2, 3; E8 finding 9): on-time rows by member key | action_items | own:10-8 |
| E5 A-7: file findings 6, 7, 8, 11, 12 | action_items | terminal:wontfix-accepted (DW-297..DW-300); finding 11 occurrence on DW-171 |
| E2 A-8 (R-4): repeat install over changed rows | action_items | own:10-8 (decided: stop per the spine's compare rule) |
| DW-286 (U-81): OcuCandidate detail limits | ledger (orchestrator) | own:10-0 |
| DW-287 (U-92): failed cube build in Recompute.Apply | ledger (orchestrator) | moved to Epic 7 by the orchestrator |
| DW-230, DW-264 | ledger | skipped: waiting on the owner (U-99, U-94) |
| DW-165, DW-192, DW-193, DW-243 | ledger | kept: routed to Story 7.2 (Epic 7 in flight) |

## Verification

Setup (each call exports `TMPDIR` = the session scratchpad). Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-100-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`. Class call (S = stack, C = class): `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC`; expected: every method passes and the count equals the class's `Test` methods. Destructive checks run only on this throwaway stack, never on slot B.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS (includes `test_items.py` and `test_reference_figures.py`).
- (loop) `bash ci/tests/steps.test.sh && python3 -I ci/steps.py check` -- expected: PASS, six PASS lines.
- (loop) `python3 -I ci/signature.py check && bash ci/tests/signature.test.sh && bash ci/static-checks.sh` -- expected: PASS, 37 seams.
- (loop) Slot B compile only: `iris_server_info` (server `ocudocket-slot-b`, IRIS 2026.1, web 52861), then `iris_doc_load`/`iris_doc_compile` (namespace `SC`) of each changed class -- expected: compiles clean. No test runs on the slot.
- (loop) `bash ci/stack.sh up --name s100 --from "$D" > "$TMPDIR/s100.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On s100, one class per call: `OcuDocket.Test.Ops.CandidateDeclarationsTest`, `OcuDocket.Test.BI.WarehouseCubesRecomputeTest`, `OcuDocket.Test.BI.InventoryTest`, `OcuDocket.Test.BI.SalesAndShipmentsTest`, `OcuDocket.Test.BI.OnTimeRecomputeTest`, `OcuDocket.Test.Flow.RecomputeTest`, `OcuDocket.Test.Flow.ShapeTest` -- expected: all pass.
- (loop) `bash ci/stack.sh down --name s100` -- expected: this session's stack is gone.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0 (includes `ci/tier2/step-one.test.sh` with `PART003`); record the seconds against the `tier2` job's cap and raise its `timeout-minutes` in `.github/workflows/ci.yml` if the run passes 75% of it.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

Planned mutations (Rule 19; the implement stage records each as `mutation: <change> → <red test>`): add `text` back to `parameters` (the breach test red); remove the writer's length check (the raw 32001 assertion red); set one warehouse declaration's `OverCandidates` to 1 (the seam check and `WarehouseCubesRecomputeTest` red); remove the pairing rule from `RULES` (the steps.test.sh "kind with no declaration" mutant red); read only the step 1 owner in the part rule (the step 2a part probe red); stop watching money at risk (the stated money-at-risk test red); make the contract tie compare nothing (the changed-contract probe red).

Mutations run (Rule 19; each reverted, tree byte-identical):
- mutation: add `text` back to the kinds of `parameters` in `items.py` -> `test_a_text_is_a_breach_in_every_stored_part_naming_the_field` (three subtests red: params, facts params, options params)
- mutation: remove the length check from `CandidateWriter.WorkObject` (`CheckLengths` call replaced by an OK status), loaded on s100 -> `CandidateDeclarationsTest.TestTheWriterStoresADetailOfItsLengthAndRefusesOneOverItWithNoRecord` red
- mutation: set `SalesOrdersCube` `OverCandidates` to 1, loaded on s100 -> `WarehouseCubesRecomputeTest` (both tests red) and the `ci/tests/signature.test.sh` warehouse-cubes mutant (seam check red)
- mutation: remove the pairing rule from `RULES` in `ci/steps.py` -> `ci/tests/steps.test.sh` "a kind has no declaration" (and the other five pairing mutants) red
- mutation: read only the step 1 owner in `parts_named_by_the_files` -> `test_a_contract_part_that_only_a_step_2a_list_names_is_a_problem_naming_the_file` red
- mutation: stop watching money at risk (`is_money_at_risk` returns False) -> `test_a_money_at_risk_a_line_states_is_found_and_an_example_entry_for_its_path_allows_it` and `test_the_scan_watches_the_need_figures_and_the_money_at_risk_of_step_2a_and_no_other_decision_order_figure` red
- mutation: make the contract tie compare nothing (`elif given != want` made `elif False`) -> `test_a_changed_deadline_or_money_at_risk_in_a_contract_fails_naming_the_file_the_uid_and_the_figure` red (both subtests)
- mutation: add `text` back to the effect figures (`items.py` L318) -> `test_a_text_is_a_breach_in_every_stored_part_naming_the_field` red (the effect `before` and `after` subtests)
- mutation: add `text` back to the week cells (`items.py` L347) -> the same test red (the week-cell subtest)
- mutation: remove `text` from the row-cell kinds (`items.py` L374) -> `test_a_text_is_still_a_row_cell_which_is_never_stored` red
- mutation: replace the length check of `fields` with `if False:` -> `test_a_detail_over_the_length_is_a_breach_that_names_the_candidate_and_both_lengths` red; `>` made `>=` -> `test_a_detail_of_exactly_the_length_is_kept` red
- mutation: `If length > limit` made `If length >= limit` in `CandidateWriter.CheckLengths`, loaded on s100 -> `CandidateDeclarationsTest.TestTheWriterStoresADetailOfItsLengthAndRefusesOneOverItWithNoRecord` red (the exact-32000 write)
- mutation: limit the writer's check to the attribute `detail`, loaded on s100 -> the same test red (the over-length `cause` probe)
- mutation: read a part only when a whole string is one part id (`findall` made `fullmatch`) in `test_reference_figures.py` -> `test_a_contract_part_that_only_a_step_2a_list_names_is_a_problem_naming_the_file` red

QA stage (Rule 19; each reverted, tree byte-identical):
- `ci/tests/steps.test.sh` (QA): added the pairing case "an abstract declaration of the kind is no pairing". mutation: drop the `ABSTRACT` test from `declarations_of_kinds` in `ci/steps.py` -> that case red (rc 0, no FAIL line)
- `python/tests/test_reference_figures.py` (QA): added `test_a_decision_of_a_kind_with_no_decision_order_figure_is_a_problem_and_one_under_another_date_is_not_checked`. mutation: `decision_differences` skips a kind with no decision-order figure -> that test red; mutation: the `as_of in DATES` filter widened to any date -> the same test red
- `CandidateDeclarationsTest.TestTheWriterStoresADetailOfItsLengthAndRefusesOneOverItWithNoRecord` (the implement stage's unverified risk, no new test): mutation: `CandidateWriter.Write` refuses the over-length candidate only after the plans of the valid candidates are applied (error held in a process-private global, loaded on q100) -> "nothing was changed" and "nor has the valid candidate that comes first in its batch" red; the original class reloaded, the class green again.

Code review stage (Rule 19; each reverted, tree byte-identical; the stack runs on the session's own throwaway stack cr100, torn down):
- mutation: take `CandidateKpiDeclaration` out of `BASES` in `ci/steps.py` -> `ci/tests/steps.test.sh` "a concrete candidate declaration declares no Step" red
- mutation: report a Step mismatch as "has no class" in `rule_pairing` -> `ci/tests/steps.test.sh` "a declaration has another Step" red (the case now asserts its reason)
- mutation: drop the underscore filter from the shared `plug_in_modules` -> both the "(python plug-ins)" and the "(plug-in pairing)" rules FAIL on `__init__.py`, and `steps.test.sh` is red (the repository case and every allowed case)
- mutation: the figure scan watches every `decision-order.*` figure -> `test_the_scan_watches_the_need_figures_and_the_money_at_risk_of_step_2a_and_no_other_decision_order_figure` red (its `kind` line is reported)
- mutation: `CandidateWriter.CheckLengths` swaps the two lengths in its message, loaded on cr100 -> `CandidateDeclarationsTest.TestTheWriterStoresADetailOfItsLengthAndRefusesOneOverItWithNoRecord` red on both the `detail` and the `cause` refusal (the earlier `$Find` checks stayed green under this mutant); the original class reloaded, the class green (7 of 7)

Shared surfaces: `ci/steps.py`'s rule count (5 to 6, asserted by `steps.test.sh`); `ci/seams.txt` and the seam count (36 to 37, asserted by `signature.test.sh`); `EXAMPLES` in `test_reference_figures.py`; the `contract/lots.json` example part (asserted by `ci/tier2/step-one.test.sh`); the typed values `items.py` accepts in stored parts (every fixture that put `text` there); `InventoryTest`'s method count (one fewer); the facts of the warehouse cubes (every test leaves them built). Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-286 (U-81): `items.py` refuses `text` in every stored part (a row cell keeps it) and `CandidateWriter` refuses a string field longer than its attribute's `maxLength` before any write, naming the uid, the attribute and both lengths; E8 A-1: the vacuous install test is replaced by `WarehouseCubesRecomputeTest` (one Recompute through the gate, one fact per source row) plus a `warehouse-cubes` seam; E9 A-3: a sixth `ci/steps.py` rule pairs every `kinds`/`jobs` plug-in with its `CandidateKpiDeclaration`; E9 A-5: the figure scan reads both owners' parts, watches money at risk, and ties contract decisions to `decision-order.<kind>.*`. `Flow/Recompute.cls` and every other contended path are untouched.

**Files changed.**
- `src/OcuDocket/Flow/CandidateWriter.cls`: declared-length refusal (`CheckLengths`) before any write.
- `python/ocudocket/items.py`, `python/tests/test_items.py`: text refused in stored parts; breach tests per part; length tests at 32000 and 32001.
- `src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls`: writer test at the limit, one over, and an over-length cause.
- `src/OcuDocket/Test/BI/WarehouseCubesRecomputeTest.cls` (new), `InventoryTest.cls`, `SalesAndShipmentsTest.cls`: the recompute test; vacuous test removed; comments corrected.
- `src/OcuDocket/Ops/{Inventory,SalesOrders,SalesLines,SupplyShipments}Cube.cls`: `OverCandidates = 0` stated.
- `ci/signature.py`, `ci/seams.txt`, `ci/tests/signature.test.sh`: the `warehouse-cubes` seam (37 seams).
- `ci/steps.py`, `ci/tests/steps.test.sh`, `ci/static-checks.sh`: plug-in pairing rule, six PASS lines.
- `python/tests/test_reference_figures.py`, `contract/lots.json`, `ci/tier2/step-one.test.sh`: wider scan, contract tie, `PART003` example.

**Review.** One pass, four layers: patches applied 6 (2 medium: the batch order of the writer test and the generic-attribute probe; 4 low: three comments, the IndexError guard, the docstring line, the vacuous assertion, and the missing mutation lines); deferred 0; rejected findings carry their reasons in the Review Triage Log.

**Follow-up review recommended:** true. Two medium patches were applied. Unverified risk: the writer test's new batch order was not mutation-tested against a check moved into the write loop (the recorded mutations are the length boundary and the detail-only limit).

**Verification.** `python-unit` 627 tests pass; `steps.test.sh`, `signature.py check` (37 seams), `signature.test.sh` and `static-checks.sh` pass; changed classes compile on slot B; `CandidateDeclarationsTest` passes on s100 after the patches (the other six loop classes passed before the comment-only patches); `ci/tier.sh 2` rc=0 in 354 s (60 classes, 522 methods, 9 scripts; under 75% of the job cap, so no `timeout-minutes` change); `ci/tests` sweep `[a-m]*` and `[n-z]*` has no RED line. s100 and the tier stack are torn down.

**Footprint extensions (none contended).** `python/ocudocket/items.py`, `python/tests/test_items.py`, `python/tests/test_reference_figures.py`, `src/OcuDocket/Ops/*Cube.cls`, `src/OcuDocket/Test/Ops/CandidateDeclarationsTest.cls`, `src/OcuDocket/Test/BI/*`, `ci/signature.py`, `ci/seams.txt`, `ci/steps.py`, `ci/static-checks.sh`, `ci/tests/steps.test.sh`, `ci/tests/signature.test.sh`, `ci/tier2/step-one.test.sh`, `contract/lots.json`.

**Residual risks.** `Flow/Shape.cls` still accepts `text` in parameters when rendering (harmless, the interface refuses to store it). The Rule 20 recommendation of Design Notes 5 (spine row "Items of step 2a" naming `text` as a row-cell value only) stays with the lead.
