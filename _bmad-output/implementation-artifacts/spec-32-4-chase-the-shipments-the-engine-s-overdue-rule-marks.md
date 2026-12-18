---
title: 'Story 32.4: Chase the shipments the engine''s overdue rule marks'
type: 'bugfix'
created: '2026-12-12'
status: 'done'
baseline_revision: '78148acfea510a5f345d16887a323d2632317529'
baseline_commit: '78148acfea510a5f345d16887a323d2632317529'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Short today's rows flag the shipments the engine's overdue rule marks (`deliveries.is_overdue`), but its chase (`_past_requested`) marks a second set: the listed shipments whose requested delivery date is before the as-of date. On December 14 the screen says 4 overdue while the Approve chases 3, and the two sets differ by two shipments (DW-608).

**Approach:** Delete the kind's second rule. The chase, the `chased` option parameter and the `chased.*` figures all take the listed shipments the rows already flag overdue (the `overdue` field `_shipments` gets from `deliveries.is_overdue`, the shared overdue rule, AD-4). Update the December 14 expected figures (the only moved figures), the tier 1 tests that pin the old rule, the README part, and add a December 14 test at tier 1 and tier 2 that fails when rows and chase name different shipments.

## Boundaries & Constraints

**Always:** One rule: the chase set is computed from `shipment["overdue"]` of `_shipments` (itself `deliveries.is_overdue`), never by a second date test and never by a copy of the engine rule. Chase operations keep their shape and order (one `set SupplyShipment <uid> {ocuChasedTime: "@now"}` per shipment, row order: ship date, then uid; no other write). December 11: every figure and every expected file byte-identical. December 14: only `short-today.part001.chased.shipments` (3 -> 4) and `short-today.part001.chased.units` (1080 -> 1047) in `expected/supplied/2026-12-14/short-today.json` change. Tier 2 and tier 3 runs happen only on a throwaway `ci/stack.sh` stack (one per lane), never on slot C. Constant SQL with `?` parameters only.

**Never:** Edit a held file (`ShortTodayListTest.cls`, `ShortTodayPlanTest.cls`, `DecisionPlanCase.cls`, `test_reference_figures.py`, `FigureGateTest.cls`, the PRD addendum, `epics.md`, any planning artifact). Add or change an engine function (`python/ocudocket/engine/**` is read only). Change `OcuDocket.Text.ShortToday` (no catalog text changes; Story 32.3 owns that file). Remove the `chased.*` figure names. Touch Epic 26's stories. Change any other December 14 figure; if one moves, HALT `blocked` with the measurement.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday (DW-608) | supplied, as of 2026-12-11, PART001 | rows flag 1 overdue: `d9882c88-e199-4d8b-a7c6-42243814230c` (440); plan of both options chases exactly that shipment; `chased.*` = `overdue.*` = 1 / 440 (unchanged) | none |
| Monday (DW-608) | supplied, as of 2026-12-14, PART001 | rows flag 4 overdue: `d9882c88-...` 440, `cbe56f78-404e-4c9c-9dae-1df0fc329629` 210, `5b2b1e26-e10d-48fc-90d2-22e30e4f4551` 280, `a91f55ee-528e-43a5-9dfc-97b445ea05e6` 117; plan of both options chases exactly those four in row order; `chased.*` = `overdue.*` = 4 / 1047; option param `chased` count 4 | none |
| Past requested, not overdue | as of 2026-12-14, `a4d7b9fc-95b6-4c94-b1f9-dbc8a34f44d0` (shipped 12-10, requested 12-12, 430) | not chased (its row shows an estimated arrival) | none |
| Overdue, no requested date | tables with every shipment's requested delivery date blank | the chase is unchanged from the dataset's (the requested date is not read) | none |
| Nothing overdue | tables where every shipment on the way was shipped on the as-of date | `operations: []`; the pack list is unchanged | none |
| No delivery on record | tables where no shipment has a delivery date (longest delivery None) | no row flagged overdue, `operations: []` | none |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/short_today.py` -- the kind. `_shipments` (:129-152) sets `overdue` from `deliveries.is_overdue` per listed shipment; `_rows` (:207-232) flags a row overdue by that field; `_past_requested` (:235-238) is the second rule to delete; used by `_option` (:244, `chased` param), `plan` (:355-357, operations) and `figures` (:392-394, `chased.*`). `figures` already filters `overdue` (:375) for `overdue.*`. Module doc :39-40 and :46-47 describe the old chase.
- `python/ocudocket/engine/deliveries.py:181` `is_overdue` -- THE SHARED OVERDUE RULE (Epic 2, Story 2.2; AD-4), with `overdue_shipments` (:190) and `estimated_arrival` (:200) asking it. Read only.
- `expected/supplied/2026-12-14/short-today.json` -- `chased.shipments` 3, `chased.units` 1080 (to 4, 1047). `expected/supplied/2026-12-11/short-today.json` -- unchanged (1, 440).
- `python/tests/test_short_today_plan.py` -- not held. :167-189 builds the wanted set with the requested-date test; :221-227 `MondayPlanTest.test_the_chase_is_the_requested_delivery_date_and_not_the_overdue_rule` asserts the sets differ; :232-240 two edge tests of the requested date (`EdgePlanTest`, run at both dates via `MondayEdgePlanTest`). Helpers `planned`, `candidate_of`, `changed`, `named`, `the_part`, `tables`, `context` from `tests.test_short_today` (:1-84).
- `python/tests/test_short_today_catalog.py:182` -- literal "3 shipments are marked as chased." (Monday); :181 reads the figure.
- `python/tests/test_readme_short_today.py:84-98` -- pinned phrases, incl. "past its requested delivery date" (:94).
- `docs/readme/38-short-today.md:20-22` -- "The chased shipment" paragraph: old rule sentence and the Dec 14 figures (3, 1,080) by `expected` markers.
- `python/ocudocket_io/recompute.py:52` `rows` and `:72` `plan` -- the bridge targets (`OcuDocket.Rules.Bridge.Call("ocudocket_io.recompute:rows"|"...:plan", args)`), args = `OcuDocket.Flow.Recompute.Arguments(context)` then kind, subject (, option). Pattern: `ShortTodayPlanTest.PlanOf` (:205-214, read only) and `OcuDocket.Flow.Lists` (:252). A context at another as-of: `KeyCellTest.Context` (:41-47).
- Held, read only, stay green at Dec 11 (same one shipment): `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` (asserts op count = `chased.shipments` = 1; messages at :285, :291 still say "past its requested delivery date"), `ShortTodayListTest.cls` (:306-311 overdue cells = `overdue.shipments`). `ci/tier3/short-today.test.sh` runs at 2026-12-11 and reads `chased.shipments` from expected (no change).

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/kinds/short_today.py` -- replace `_past_requested` with one helper (e.g. `_overdue(one)`: the listed shipments whose `overdue` is true, row order) and use it in `_option`, `plan` and `figures` (both `overdue.*` and `chased.*`, so the two can never differ); delete the requested-date test; rewrite the module doc lines on the chase and on `chased.*` (contract, not history) -- DW-608, AD-4.
- `expected/supplied/2026-12-14/short-today.json` -- `chased.shipments` 3 -> 4, `chased.units` 1080 -> 1047, nothing else; regenerate from `figures()` and confirm `git diff -U0 -- expected/` shows exactly those two lines -- the moved figures.
- `python/tests/test_short_today_chase.py` (new) -- tier 1, both dates, both options: the uids of the rows `detect` flags overdue (row i <-> the i-th on-the-way shipment carrying the part sorted by ship date and uid, checked by supplier and ship-date cells) equal the uids of `plan`'s operations, in order; at 2026-12-14 the set is the four uids above, `a4d7b9fc-...` is absent, and its size equals `named("overdue.shipments")` and `named("chased.shipments")`; `chased.units` = `overdue.units` on both dates; plus the matrix edge rows "Past requested, not overdue" and "No delivery on record". Counts and units are read from expected/ through `named` (never literal: `test_reference_figures`' stated-figure scan watches 1047, a 4-digit figure); shipment uids are no expected figure and may be literal -- DW-608 pinning test.
- `python/tests/test_short_today_plan.py` -- wanted set at :167-189 becomes the shipments `deliveries.is_overdue` marks (rename the test); `MondayPlanTest` :221 becomes "the chase is the overdue rule" (`assertEqual` of the two figures and of op uids with the flagged rows); replace the two requested-date edge tests with "Nothing overdue" and "Overdue, no requested date" (matrix) -- stale pins of the old rule.
- `python/tests/test_short_today_catalog.py:182` -- "3 shipments are marked as chased." -> "4 shipments are marked as chased." -- test string moved by the figure.
- `docs/readme/38-short-today.md:22` -- replace the rule sentence with the Public text below; keep every marker; the Dec 14 values become 4 and 1,047 (`ci/readme.py` checks them). `python/tests/test_readme_short_today.py` -- replace the pinned phrase "past its requested delivery date" with "the same shipments its rows mark as overdue" and assert "requested delivery date" no longer appears in the part.
- `src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls` (new, extends `%UnitTest.TestCase`, tier 2, read only, STACK ONLY) -- one `Test` method: a context loaded from the instance with `AsOf` set to "2026-12-14", asks the instance (bridge, as Approve and Lists do) for the short today rows of the part `ShortTodayListTest.Figures("step-3-engine")` names and for the plan of each option; maps each op uid by constant SQL (`SC_Data.SupplyShipment` ship date and supplier, the supplier's name, the part's units on `SC_Data.SupplyShipmentLine`) to (supplier name, shipped date, units) and asserts that multiset equals the rows whose arrival cell is the overdue key, and that the count equals the Dec 14 `overdue.shipments` figure read from expected/ (no literal figure). Writes nothing; follows the pre-write checklist -- integration AC.

**Acceptance Criteria:**
- Given short today on December 14 over the supplied dataset, when it lists its rows and the plan of either option is asked (tier 1 and, through the instance's bridge, tier 2), then the chased shipments are exactly the rows flagged overdue (four, 1,047 units), and the test fails if the kind chases by any other rule.
- Given the kind's source, when it is searched, then no requested-delivery-date test remains in `short_today.py` and the chase set is taken from the `overdue` field `deliveries.is_overdue` sets.
- Given December 11, when every test of this story and `git diff -- expected/supplied/2026-12-11/` run, then nothing differs and the chase is still the one shipment `d9882c88-...` of 440.
- Given December 14, when `git diff -U0 -- expected/` runs, then the only change is the two `chased.*` lines of `short-today.json` (3 -> 4, 1080 -> 1047).
- Given the README part, when `python3 ci/readme.py check` and `test_readme_short_today` run, then both pass and the part states the new rule.
- Given a throwaway stack at the default install (December 11), when the held `ShortTodayPlanTest`, `ShortTodayListTest` and `ci/tier3/short-today.test.sh` run unchanged, then they pass (the write path chases the same one shipment).

### Review Findings

Code review 2026-12-12 (full review, four layers: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor; diff `78148acf..HEAD`, clean tree, no untracked file). 19 raw findings: 4 entries after grouping (high 0, medium 1, low 3) and 8 rejected. 3 patched in this pass, 1 deferred (DW-653, pre-existing, decision-pending). No HIGH. Checks the lead asked for: AD-4 holds (no second date rule in the kind, its plan, figures or option parameters; `requested` remains only for sales order lines; the engine rule is not copied, tests call `deliveries.is_overdue`); December 11 byte-identical (`git diff --exit-code 78148acf -- expected/supplied/2026-12-11/` rc 0) and only the two `chased.*` lines of `2026-12-14/short-today.json` moved; AD-28 (`git diff 78148acf --stat -- contract web src/OcuDocket/Api src/OcuDocket/Flow python/ocudocket/engine`) empty; no held file touched; no British spelling and no non-ASCII byte in the added lines. Rule 3: the tier 3 script covers the write over HTTP at December 11, the tier 2 class covers the instance's rows and plan at December 14, and this review ran the tier 3 flow once at a December 14 install (see Verification): the write at December 14 is measured, so it needs no committed pin.

- [x] [Review][Patch] [low] Rule 19: AC 1's recorded mutation was stale (after `requested` was dropped it "reads a missing key", so it proved a crash), and AC 3, AC 4 and AC 6 had no `mutation:` line [spec `## Verification`] -- each applied, observed red and reverted byte-identical (`cmp` with a scratch copy, `git status --short` and `git diff --stat` unchanged); lines recorded under Verification (CR). (edge-case-hunter+verification-gap)
- [x] [Review][Patch] [low] `MondayPlanTest.test_the_chase_is_the_overdue_rule` compared only counts where the task asks for the op uids against the flagged rows, so a plan chasing four wrong shipments passed it [python/tests/test_short_today_plan.py:226] -- it now compares the operations' uids with the uids of the rows flagged overdue, in row order; a count-keeping swap mutation turns it red (Verification). (acceptance-auditor+blind-hunter)
- [x] [Review][Patch] [low] One module-doc line of the kind was 148 characters, wider than any other line of the docstring [python/ocudocket/kinds/short_today.py:49] -- rewrapped. (acceptance-auditor+blind-hunter)
- [x] [Review][Defer] [med] The overdue row cell reads "Longer than any delivery on record" (PRD FR-21's wording, the contract's example, catalog `short-today.row.overdue`), but the overdue rule is "at least as long as" (PRD glossary, `deliveries.is_overdue` `>=`): as of December 14, `5b2b1e26-...` and `a91f55ee-...` are on the way exactly 7 days, the longest delivery, and their rows claim more; the README part now states the `>=` rule beside them [src/OcuDocket/Text/ShortToday.cls:51; prd.md:502 vs :142] -- deferred: pre-existing (the rows showed it before this story), the catalog belongs to Story 32.3 and this story may not change it, and the fix is a wording call on PRD text and the contract; DW-653 decision-pending owner=burndown. (acceptance-auditor+blind-hunter)

**Rejected:**
- `false` (edge-case-hunter) the tier 2 class takes the instance's settings, so a changed minimum-days setting could stop PART001 being short: `short_today` reads only `asOf` from the context (`_worked`), never its settings.
- `false` (acceptance-auditor) the implement stage changed slot C: Rule 21 makes loading and compiling code the slot's purpose; the compile check wrote no data and ran no test, and `mutates_shared_runtime` is about data writes.
- `low` (edge-case-hunter) a fractional shipped quantity would make the tier 2 key's units differ from the rounded row cell: the class is STACK ONLY over the supplied dataset, whose units are whole, and a mismatch fails loudly; the fix adds normalization for data the class never reads.
- `low` (edge-case-hunter) a SQL error at fetch in `KeyOf` reads as "names no shipment of the part": the assertion still fails loudly; the fix adds guards for no reachable case.
- `low` (edge-case-hunter) with a longest delivery of 0 days, "Nothing overdue" would still flag shipments shipped on the as-of date: only after a dataset change, and the test then fails loudly.
- `low` (verification-gap+acceptance-auditor) `ShortTodayChaseTest` has run only first on fresh stacks, never in `ci/tier.sh 2`'s order: it reads install state that none of the 67 classes before it writes (verification-gap checked each), and a leftover would turn it red, not green; reopen_if: `ci/tier.sh 2` reports `ShortTodayChaseTest` red while it passes alone on a fresh stack.
- `low` (blind-hunter, with the auditor's heading note) the README sentence's "its rows mark as overdue" names words the rows do not show, and the heading "The chased shipment" stays singular: the sentence is the lead-ruled public text (U-217, veto window) and the fix would change it; the heading predates this story and names the default install's one shipment. For the lead to attach to U-217 if wanted.
- `low` (blind-hunter) the tier 2 class never reads `chased.*`, the chased units total or the options' `chased` parameter: its multiset keys carry each shipment's units, `chased.*` equals `overdue.*` through one helper (pinned at tier 1 and by the install's figure gate), and the `chased` parameter was observed over HTTP at a December 14 install in this review ("4 shipments are marked as chased.").

## Spec Change Log

## Review Triage Log

### 2026-12-12 — Review pass
- verdicts: 16 findings — high 0, medium 0, low 12, false 4, maybe-false 0 (a claim two layers made shares one row)
- findings:
  - `[low]` `patch` blind: the shipment field `requested` of `_shipments` is dead after the delete, and its doc line still describes it (also edge-case hunter) — field and doc line removed; tier 1 loop, python-unit and stack classes re-run green.
  - `[low]` `patch` blind: one module-doc line past the file's width — rewrapped.
  - `[low]` `patch` verification-gap: no recorded mutation for the tier 2 `ShortTodayChaseTest` — applied on a throwaway stack (the kind's `_overdue` also takes `a4d7b9fc-...`), red, restored byte-identical (`cmp`), green again; line recorded under Verification.
  - `[low]` `reject` blind and edge: tier 2 key falls back to an empty supplier name where the rows show the supplier id (also an equal twin triple of supplier, ship date and units) — the supplied dataset names every supplier and has no twin; the fix adds branches for datasets the class never reads; tier 1 compares by uid.
  - `[low]` `reject` blind: tier 2 reads December 14 only — Friday's write is pinned by the held `ShortTodayPlanTest` and the tier 3 script, which ran green; the held class cannot be edited.
  - `[low]` `reject` blind: `Figure` copies `ShortTodayListTest.Figure` — that class is held; a new class beside it is the spec's rule.
  - `[low]` `reject` blind: tier 1 tests overlap, catalog string is literal, uids are literal — the literal string is the spec's task text; uids are named by the spec as no expected figure; overlap costs nothing.
  - `[low]` `reject` blind: README wording vague, handoff document row — the sentence is the lead-ruled public text (U-217), implement it exactly; the handoff row is outside this story.
  - `[false]` `reject` edge: `ShortTodayListTest.FirstPart` reads the December 11 file — the class asserts `expectedCount > 0` for the December 14 figure of that part, and it ran green (PART001 on both dates).
  - `[false]` `reject` edge: `Figure` returns empty and the run continues — `AssertTrue(expectedCount > 0)` fails the empty value.
  - `[low]` `reject` edge: row to shipment matching ignores the units cell in tier 1 — the order and uid equality is already pinned by supplier, ship date and the sorted uid; no reachable swap on the supplied dataset.
  - `[low]` `reject` edge: held `ShortTodayPlanTest` messages still say requested date — held; the spec records the wording follow-up for after Epic 25.
  - `[false]` `reject` edge and gap: spec Auto Run Result reads `ready-for-dev` — finalize writes it.
  - `[low]` `reject` gap: ACs 2, 3, 4, 6 carry no mutation line — command-checked ACs (`git diff`, held classes), exempt in the spec; AC 2 is pinned by the AC 1 mutation.
  - `[low]` `reject` gap: bare `assert` in the tier 1 helper — never run with `-O`; the guard stays.
  - `[false]` `reject` gap: planning text not applied — the spec gives it to the lead.
  - Intent alignment (descriptive, no findings): the diff implements the plug-in reading (rows, plan, figures through the bridge); the Approve write is pinned at December 11 by the held tier 2 class and the tier 3 script, as the spec decides.

## Design Notes

**Measured on the merged code (tier 1, `_worked`/`plan` over the supplied CSV dataset, tree 44a1286c; "after" by an in-memory replacement of `_past_requested` with the overdue filter, no file changed):**
- December 11, before: rows flag overdue 1 (`d9882c88-e199-4d8b-a7c6-42243814230c`, shipped 12-03, requested 12-10, 440); chase 1, the same uid. After: identical; every figure of the kind equals the expected file; the item is byte-identical.
- December 14, before: rows flag overdue 4 / 1,047 (`d9882c88-...` 440, `cbe56f78-404e-4c9c-9dae-1df0fc329629` 210, `5b2b1e26-e10d-48fc-90d2-22e30e4f4551` 280, `a91f55ee-528e-43a5-9dfc-97b445ea05e6` 117); chase 3 / 1,080 (`d9882c88-...`, `cbe56f78-...`, `a4d7b9fc-95b6-4c94-b1f9-dbc8a34f44d0` 430, shipped 12-10, requested 12-12). After: chase = the four overdue uids, 4 / 1,047; only the two `chased.*` figures and the options' `chased` param (3 -> 4) move; every other item field is identical. The longest delivery on record is 7 days on both dates.

**Moved figure (to the Planner):** `expected/supplied/2026-12-14/short-today.json`: `short-today.part001.chased.shipments` 3 -> 4 and `short-today.part001.chased.units` 1080 -> 1047. Test strings: `python/tests/test_short_today_catalog.py:182` "3 shipments are marked as chased." -> "4 shipments are marked as chased."; README `docs/readme/38-short-today.md:22` "3 shipments, with 1,080" -> "4 shipments, with 1,047". The Monday result sentence becomes "... 4 shipments are marked as chased." No December 11 figure moves.

**Decided in-stage:**
- `chased.units` moving (1080 -> 1047) is part of the chase move DW-608 names (the units on the chased set), not "another figure": it cannot stay 1080 once the set changes. Flagged here so the lead reports both lines.
- `chased.*` figures are kept (they now always equal `overdue.*`): removing names would change both dates' files.
- One helper serves rows-derived figures and chase, so `overdue.*` and `chased.*` cannot drift (Rule 2: extends `_shipments`/`is_overdue`, copies nothing).
- Tier choice: the pinning test is tier 1 (uids). The tier 2 class checks the same at the bridge on December 14 without writing; the write itself (executor) is proven at December 11 by the held tier 2 class and tier 3 script, unchanged, because a December 14 Approve would need the held `DecisionPlanCase` and the as-of is set at install only.
- PRD `prd.md:152` ("marks the late shipment as chased", inside U-195's marker) states no rule and is Story 32.5's leave-as-is line: not amended here. `.working/source-extract.md` is a working note, not a live copy: not amended.

**Shared overdue rule:** `ocudocket.engine.deliveries.is_overdue` (with `overdue_shipments`) is "the shared overdue rule". Epic 26 (chase overdue shipments, FR-21) extends it; its stories are not edited here.

**Overlap with Story 32.3 (planned, waits for Epic 25; the second to land adapts):** `docs/readme/38-short-today.md:22` (32.3 rewords "440 candy canes"; 32.4 rewrites the rule sentence and the Dec 14 values); `python/tests/test_readme_short_today.py:84-98` (both edit the pinned-phrase list); `python/tests/test_short_today_catalog.py` method at :162-182 (32.3 re-pins :166/:171; 32.4 :182). 32.4 does not touch `ShortToday.cls`; 32.3 does not change `short_today.py`.

**Held-file grant:** none needed (the held classes read December 11, where the count stays 1 and the uid is the same). Wording follow-up after Epic 25 merges (optional, not blocking): `ShortTodayPlanTest.cls:285` message "one shipment is past its requested delivery date on the date the class reads at" -> "one shipment is overdue on the date the class reads at"; `:291` "one operation for each shipment past its requested delivery date" -> "one operation for each overdue shipment".

**Public text (veto item):** README `docs/readme/38-short-today.md:22`, first sentence: "Approving either option also marks as chased each shipment on the way that carries the part and is overdue: on the way at least as long as the longest delivery on record, the same shipments its rows mark as overdue." (The rest of the paragraph keeps its markers; the Dec 14 clause reads "4 shipments, with 1,047".) No catalog text changes.

**Needs planning change (the lead applies, marker `[AMENDED 2026-12-12, Story 32.4, DW-608]`):**
- `_bmad-output/planning-artifacts/epics.md:65` (FR-15) "marks as chased the listed shipments past their requested delivery date (one shipment of 440 candy canes)" -> "marks as chased the listed shipments that are overdue, the same ones its rows flag (one shipment of 440 candy canes as of December 11; four, of 1,047, as of December 14) [AMENDED 2026-12-12, Story 32.4, DW-608]"
- `epics.md:6556` (Story 23.2) "for each listed shipment past its requested delivery date" -> "for each listed shipment the engine's overdue rule marks, the same shipments its rows flag as overdue [AMENDED 2026-12-12, Story 32.4, DW-608]"
- `epics.md:6557` "**And** for the supplied dataset that is one shipment, of 440 candy canes" -> "**And** for the supplied dataset that is one shipment, of 440 candy canes, as of December 11, and four, of 1,047, as of December 14 [AMENDED 2026-12-12, Story 32.4, DW-608]"
- `epics.md:6562` "the same late shipment is marked as chased" -> "the same overdue shipments are marked as chased [AMENDED 2026-12-12, Story 32.4, DW-608]"
- `_bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/prd.md:425` (FR-15) "The action records the pack list and marks as chased the listed shipments that are past their requested delivery date. For the supplied dataset that is one shipment, of 440 candy canes." -> "The action records the pack list and marks as chased the listed shipments that are overdue (section 3, "Overdue shipment"), the same shipments the list flags as overdue. For the supplied dataset that is one shipment, of 440 candy canes, as of December 11, and four, of 1,047, as of December 14. [AMENDED 2026-12-12, Story 32.4, DW-608]"
- `_bmad-output/implementation-artifacts/spec-23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s.md:24` "for each listed shipment past its requested delivery date" -> "for each listed shipment the engine's overdue rule marks [AMENDED 2026-12-12, Story 32.4, DW-608]"; `:38` "whose requested delivery date (`deliveries.supply_shipments` `requested`) is before the as-of date ... A shipment with no requested date is never chased." -> "that `deliveries.is_overdue` marks (the rows' overdue flag) ... The requested delivery date is not read. [AMENDED 2026-12-12, Story 32.4, DW-608]"; `:62`, `:78` and `:289` (Decided 1, the "Nothing past requested" row, "the AC's literal 'past its requested delivery date'") -> append " [AMENDED 2026-12-12, Story 32.4, DW-608: the chase is the engine's overdue rule; Dec 14 is 4 / 1,047]".
- No change: PRD addendum `:191` (states Dec 11 facts that stay true; held); UX `EXPERIENCE.md` (quotes the Dec 11 "1 shipment" sentence only).

**Governing ADs:** AD-4 (one quantity, one engine function; one list of rows the chase must match), AD-1 (the as-of date is an input; the kind reads no clock), AD-11 (the plan's set operations through the executor; `@now`), AD-13 (`ocuChasedTime` written by the executor only), AD-15 (the count reaches the sentence as a parameter), AD-28 (no change to `contract/`, `OcuDocket.Api`, `web/`).

**Integration ACs:** no new service or module. Consumes: `ocudocket.engine.deliveries.is_overdue` (via `_shipments`), `plugins.detect`/`plugins.plan`, the bridge targets `ocudocket_io.recompute:rows` and `:plan`. Consumed-by: `OcuDocket.Flow.Approve` and the executor (apply the chase), Story 26.3 and Story 21.2 (pin the decision), Epic 26 (extends the shared overdue rule). Integration row: the tier 2 `ShortTodayChaseTest` (the instance's rows and plan at December 14 name the same shipments).

**Ledger:** DW-608 is addressed by the Friday and Monday matrix rows and AC 1 to 4.

**Footprint extensions:** `expected/supplied/2026-12-14/short-today.json` (moved figure), `python/tests/test_short_today_plan.py`, `python/tests/test_short_today_catalog.py`, `python/tests/test_readme_short_today.py`, new `python/tests/test_short_today_chase.py`. In footprint: `python/ocudocket/kinds/short_today.py`, `docs/readme/38-short-today.md`, new `src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls`.


**Lead rulings (2026-12-12, spec gate):** the December 14 move of `chased.units` (1080 -> 1047) with `chased.shipments` (3 -> 4) is accepted as the AC's consequence and reported to the Planner as owner veto item U-217; the README sentence is filed in the same item: implement it exactly as written. No held file is edited; the two held `ShortTodayPlanTest` message strings stay until Epic 25 merges (burn-down).

## Verification

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_short_today_chase tests.test_short_today tests.test_short_today_plan tests.test_short_today_catalog tests.test_readme_short_today` -- expected: OK.
- (loop) `git diff --exit-code -- expected/supplied/2026-12-11/` and `git diff -U0 -- expected/` -- expected: rc 0; exactly the two `chased.*` lines of `2026-12-14/short-today.json`.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_reference_figures` -- expected: OK (held; run, not edited; its stated-figure scan watches integers of 4 or more digits only, so "4 shipments" is not flagged, and no new source line may state 1047 or 1,047).
- (once) `python3 ci/readme.py check` -- expected: no FAIL line.
- (once) `bash ci/tests/python-unit.test.sh` and `bash ci/static-checks.sh` (two calls, `timeout: 600000`) -- expected: rc 0.
- (once) one throwaway stack (`TMPDIR=<tmp>/claude-501/s/251290080426/scratchpad/e32 OCD_STACK_ROOT=<tmp>/claude-501/s/251290080426/scratchpad/e32 ci/stack.sh up --name v324`, after `docker compose ls -a | grep ocd-epic-32` shows nothing), one class per call with the unit-test manager, `ShortTodayChaseTest` first on the fresh stack: `OcuDocket.Test.Flow.ShortTodayChaseTest`, `OcuDocket.Test.Flow.ShortTodayPlanTest`, `OcuDocket.Test.Flow.ShortTodayListTest`, `OcuDocket.Test.Ops.FigureGateTest` -- expected: all pass; stack torn down.
- (once) after that stack is down: `OCD_TIER_ROOT=$PWD TMPDIR=<tmp>/claude-501/s/251290080426/scratchpad/e32 bash ci/tier3/short-today.test.sh` -- expected: no failure; `docker compose ls -a | grep ocd-epic-32` empty after.

**Shared surfaces:** the kind's December 14 figures (`expected/supplied/2026-12-14/short-today.json`; `test_short_today.py` figure-equality tests, `test_short_today_plan.py`, `test_short_today_catalog.py`, `test_readme_short_today.py`, `ci/readme.py`, `test_reference_figures.py`, `FigureGateTest` list unchanged: no new file); the Monday result sentence ("4 shipments are marked as chased."); the tier 2 class list (`ci/tier.sh` lists from source: one more class). Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC, to record after applying:** AC 1: restore the requested-date filter for the chase -> `test_short_today_chase` Monday red (and `ShortTodayChaseTest` red on a stack reload). AC 2: chase by `shipment["requested"] < as_of` while figures keep the overdue filter -> `test_short_today_chase` `chased.units = overdue.units` red. AC 3: `git diff --exit-code -- expected/supplied/2026-12-11/` (no mutation: a Dec 11 change is a HALT). AC 4: `git diff -U0 -- expected/` (count of changed lines). AC 5: README sentence back to "past its requested delivery date" -> `test_readme_short_today` red. AC 6: held classes unchanged; no mutation.

**Mutations applied (Rule 19), observed red, reverted (git status checked):**
- mutation: `_overdue` in `short_today.py` filters by `shipment["requested"] < one["as_of"]` -> `tests.test_short_today_chase` red (11 tests run, 11 failures: Monday plan-equals-rows, Monday four-uid set, Monday `chased` option param, "Past requested, not overdue", and "No delivery on record" at both dates); `tests.test_short_today_plan` red (9 failures: both edge rows, `MondayPlanTest.test_the_chase_is_the_overdue_rule`, and the operations-exactly test on Monday). The field `requested` of `_shipments` was dropped after this mutation; the same wrong-rule mutation now reads a missing key and is red the same way.
- mutation: `plan` operations chase by the requested date while `figures` keep the overdue filter -> `test_short_today_chase` red (9 failures, Monday uid set and plan-equals-rows, matrix edge rows).
- mutation: `chased.units` in `figures` summed by the requested date -> `test_short_today_chase.MondayChaseTest.test_the_chase_figures_are_the_overdue_figures` red (the figures of `figures()` equal for `chased.*` and `overdue.*`).
- mutation (tier 2, throwaway stack): `_overdue` in the instance's `short_today.py` takes the overdue shipments and `a4d7b9fc-...` too -> `OcuDocket.Test.Flow.ShortTodayChaseTest` red (6 failed asserts: the plan chases as many as the rows flag, the count equals the `overdue.shipments` figure, and the chased shipment `Golden Oven Bakery|2026-12-10|430` is not flagged, for both options); file restored byte-identical (`cmp`), class green again.
- mutation: README sentence back to "is past its requested delivery date." -> `test_readme_short_today` red (the pinned phrase and the absence of "requested delivery date").

**QA (2026-12-12), no test added; every AC and matrix row already has a pinning test and a recorded mutation. Observed again, tree restored byte-identical (`git checkout --`, `git status --short` empty):**
- mutation (QA, AC 1 and AC 2): the plan's operations in `short_today.py` chase the overdue shipments and any shipment whose uid starts `a4d7` (the shipment past its requested date, not overdue) -> `tests.test_short_today_chase` red (Monday and Friday: plan equals rows, flagged shipments are the date's overdue shipments, "Past requested, not overdue", "No delivery on record") and `tests.test_short_today_plan` red (23 failures in 50 tests, including `MondayPlanTest.test_the_chase_is_the_overdue_rule` and both edge rows).
- mutation (QA, AC 5): README sentence "the same shipments its rows mark as overdue." back to "is past its requested delivery date." -> `tests.test_readme_short_today` red (2 failures: the pinned phrase and the absence of "requested delivery date").
- AC 3, AC 4 (command-checked, no mutation): `git diff --exit-code -- expected/supplied/2026-12-11/` rc 0; `git diff -U0 78148acf -- expected/` shows exactly `chased.shipments` 3 -> 4 and `chased.units` 1080 -> 1047 in `2026-12-14/short-today.json`.
- AC 6 (held classes, no mutation) and the write path: on a throwaway stack `ShortTodayChaseTest`, `ShortTodayPlanTest`, `ShortTodayListTest` and `FigureGateTest` pass; `ci/tier3/short-today.test.sh` short_today_fails=0 (one shipment holds a chased time after Approve at December 11, none after the reset). The December 14 write has no real-runtime test (needs the held `DecisionPlanCase` and an install-time as-of date): the plan's operations are pinned to the rows at December 14 through the instance's bridge, and the executor's write of a plan's operations is proven at December 11.

**Code review (2026-12-12). Each mutation applied to `short_today.py`, observed red, and reverted from a scratch copy (`cmp` equal; `git status --short` and `git diff --stat` unchanged):**
- mutation (CR, AC 1 and AC 2; replaces the stale note above that the first mutation "reads a missing key"): `_shipments` carries `requested` again and `_overdue` keeps the listed shipments whose requested delivery date is before the as-of date (the old rule, restored) -> `tests.test_short_today_chase` and `tests.test_short_today_plan` red, 20 failures and no KeyError: Monday plan-equals-rows, four-uid set and `chased` parameter, "Past requested, not overdue", "No delivery on record", `MondayPlanTest.test_the_chase_is_the_overdue_rule`, the operations-exactly test, and both requested-date edge rows.
- mutation (CR, AC 3): `_overdue` takes nothing when the as-of date is December 11 -> Friday `ChaseTest` red (the flagged shipments are the date's overdue shipments, plan equals rows, the `chased` parameter) and `FridayTest.test_every_figure_of_the_kind_equals_the_expected_file` red; every Monday test stays green.
- mutation (CR, AC 4): `figures` adds 1 to `on-the-way.units` as of December 14 only -> `MondayTest.test_every_figure_of_the_kind_equals_the_expected_file` red (`short-today.part001.on-the-way.units` 2449 against 2448 in `expected/supplied/2026-12-14/short-today.json`): any December 14 figure other than the two `chased.*` lines that moves is caught.
- mutation (CR, AC 6, the December 11 write path): `plan`'s operations also chase `a4d7b9fc-...` (the figures and the `chased` parameter unchanged, so the install's figure gate passes) -> unchanged `ci/tier3/short-today.test.sh` at the default install red at check 6 ("the shipments read '2|a4d7b9fc-...'", against the 1 of `chased.shipments`), short_today_fails=1. A first try that changed `_overdue` itself was refused by the install's figure gate (`overdue.shipments` 2 against 1) before the write: that mutation did not reach the write layer, so it is not the line for AC 6.
- mutation (CR, the patched `MondayPlanTest.test_the_chase_is_the_overdue_rule`): `_overdue` swaps `a91f55ee-...` for `a4d7b9fc-...` (still four shipments) -> the test red on the uid list (element 3 differs) after its count assertion passed; the count check it replaced stayed green under this swap.
- CR evidence, the December 14 write (no committed test): a scratchpad copy of `ci/tier3/short-today.test.sh` with `as_of=2026-12-14` and `--env 'OCUDOCKET_AS_OF=2026-12-14'` on the stack, the working tree unchanged: short_today_fails=0. The install passed the figure gate at December 14; Approve of by-revenue answered 200 with "... 170 lines ship, 32 wait. 4 shipments are marked as chased."; 4 shipments hold a chased time, and the first of them reads the log entry's instant by SQL and through the data API; the reset clears them; the stack is gone.
- After the patches: the tier 1 loop line, `tests.test_reference_figures` included, 136 tests OK; `bash ci/tests/python-unit.test.sh` rc 0 (1555 tests); `bash ci/static-checks.sh` rc 0. No tier 2 class was changed in review.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The short today chase is the listed shipments its rows flag overdue (`deliveries.is_overdue`, through the `overdue` field of `_shipments`); the second, requested-date rule is gone. `chased` option parameter, plan operations and `chased.*` figures take one helper, `_overdue`. December 11 is byte-identical. December 14 moves exactly `short-today.part001.chased.shipments` 3 -> 4 and `short-today.part001.chased.units` 1080 -> 1047 (owner veto item U-217).

**Files.**
- `python/ocudocket/kinds/short_today.py`: `_past_requested` replaced by `_overdue`; the dead `requested` field and the old module-doc lines removed.
- `expected/supplied/2026-12-14/short-today.json`: the two `chased.*` figures.
- `docs/readme/38-short-today.md`: the lead-ruled sentence and the December 14 values 4 and 1,047.
- `python/tests/test_short_today_chase.py` (new): tier 1 pinning test, both dates, both options, matrix edge rows.
- `python/tests/test_short_today_plan.py`, `test_short_today_catalog.py`, `test_readme_short_today.py`: the pins of the old rule moved.
- `src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls` (new): tier 2, read only, the instance's rows and plan at December 14.

**Review.** Patches applied: 3 (all low): dead field and doc line, doc wrap, tier 2 mutation line. Deferred: none. Rejected: see the triage log, each with its reason. Follow-up review recommended: false (no high, no medium patched).

**Verification.** Tier 1 loop line (136 tests incl. `test_reference_figures`) OK after the last patch; `git diff --exit-code -- expected/supplied/2026-12-11/` rc 0; `git diff -U0 -- expected/` shows only the two lines; `python3 ci/readme.py check` no FAIL; `ci/tests/python-unit.test.sh` rc 0 (1555 tests); `ci/static-checks.sh` rc 0. Throwaway stack: `ShortTodayChaseTest` (1 method), `ShortTodayPlanTest` (8), `ShortTodayListTest` (3), `FigureGateTest` (3) all pass, `ShortTodayChaseTest`, `ShortTodayPlanTest` and `ShortTodayListTest` re-run after the last patch on a second stack; `ci/tier3/short-today.test.sh` short_today_fails=0 (before the last patch, which changes no behavior). Stacks torn down; `docker compose ls -a | grep ocd-epic-32` empty.

**Residual risks.** Planning text (PRD, epics.md, spec-23-2) still states the old rule until the lead applies the list under Design Notes. The held `ShortTodayPlanTest` messages keep the old wording until Epic 25 merges.
