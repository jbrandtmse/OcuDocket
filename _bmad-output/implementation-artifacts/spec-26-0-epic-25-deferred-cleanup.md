---
title: 'Story 26.0: Epic 25 deferred cleanup (move suppliers gives the same answer in either approval order)'
type: 'bugfix'
created: '2026-12-12'
status: 'done'
baseline_revision: '608c4c1f32ec43dc08b4fc2112ccebf6d18d9433'
baseline_commit: '608c4c1f32ec43dc08b4fc2112ccebf6d18d9433'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/spec-25-1-raise-move-suppliers-with-the-unreliable-supplier-setting.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-25-retro-2026-12-12.md'
warnings: [oversized]
deferred:
  - summary: >-
      The served sentence for the real move-suppliers reason.newly-short entry (date and key placeholders through the real
      OcuDocket.Flow.Shape on an item built by the kind) is pinned only by the tier 1 Python mirror and the synthetic KeyParamTest kind.
    evidence: |-
      Verification-gap and Intent layers: the Python catalog test re-implements Shape's key rendering; no tier 2 test serves the real
      item in the order A state. The spec assigns it to Story 26.3 (Epic 25 retro A-2).
    location: >-
      python/tests/test_move_suppliers_catalog.py
    severity: low
---

<intent-contract>

## Intent

**Problem:** The move-suppliers recommended option (`move-short`) moves only the lines of parts short now or short today. After the order short parts decision's full order is approved first, Gingerbread Cookies (10 ct) is no longer short, so the option falls from 12 lines ($8,233.00) to 4 ($2,657.50) and leaves with the unreliable suppliers the Gingerbread Cookies lines that the kind's own lateness check finds would make that part short (90 units on January 31, 2027). The two orders of approval end in different states (DW-627, Epic 25 retro F-1; owner answer U-210 option A).

**Approach:** Widen the recommended move to also take the lines of every part the lateness check finds newly short, in one pass. In that state the recommended reason names the part and states the units and the day the check found, through a new reason fragment whose placeholders the shape fills from the option's own typed parameters (a one-level extension of `OcuDocket.Flow.Shape`'s key-parameter rule). Nothing changes as installed.

## Boundaries & Constraints

**Always:**
- U-210 condition 1: `expected/supplied/{2026-12-11,2026-12-14}/move-suppliers.json` stay byte-identical, and the as-installed reason reads word for word as approved under U-204. If either would change, set the spec `blocked` with the diff; never adjust data or tests to make it hold.
- U-210 condition 4: if, after the recommended move, the lateness check still finds a newly short part in any tested state, set the spec `blocked` naming the state and the part.
- Every quantity comes from the engine (AD-4): `supply.supply`, `today.parts_short_today`, the kind's existing `_delayed` probe. The kind adds no engine function and reads no clock (AD-1). Units and the day reach the sentence only as typed parameters (`number`, `date`) and the part only as a key parameter (AD-15); never typed into the catalog.
- Tests read every stated figure from `expected/`, and state-dependent values (the newly short part, its units and day, the moved lines, the value left) are worked in the test from the engine; the reference-figure harness refuses a typed figure.
- U-207 stands: when the probe finds a new short part, `reason.short-only` and `reason.no-new-short` are not shown, and the risk note is `note.risk-only`.
- The option's name stays "Move the lines for short parts and parts short today" (UX/PRD text).

**Never:**
- Edit a held file (`held-files.txt`): `python/ocudocket/kinds/order_short_parts.py` (import and call it only), `python/tests/test_order_short_parts*.py`, `src/OcuDocket/Text/OrderShortParts.cls`, `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `ci/readme.py` (run only), or any planning artifact (PRD, `epics.md`, spine, addendum, UX mockups, `.working/`, review documents): the lead applies the planning changes below.
- Build DW-621's shared tier 2 case class or Epic 25 retro A-2's tier 2 tests (Story 26.3's). Add nothing to `contract/`, `OcuDocket.Api` or `web/` (AD-28). Add no figure to `figures()` and no `expected/` file.
- Iterate the widening: one pass is proven sufficient (Design Notes).

## I/O & Edge-Case Matrix

Measured at tier 1 (CSV reader, settings default, both dates give the same values unless named). "Full order" is order short parts' `full-order` plan (Dec 11: PART004 4,660 and PART008 10,570 units; Dec 14: 4,261 and 9,524), its creates applied as rows.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| AS-INSTALLED | Fresh dataset, Dec 11 and Dec 14 | `move-short` 12 lines, 2,302 units, $8,233.00, after $122,933.50; probe finds none; item, figures and reason identical to today (U-204 text) | No error expected |
| A: ORDER FIRST | Full order applied, then move-suppliers worked | Today: 4 lines, 1,063 units, $2,657.50 (after $128,509.00), probe finds PART004. After: 12 lines, 2,302 units, $8,233.00 (the same 12 line uids as AS-INSTALLED); premise is `reason.newly-short` naming PART004 with 90 and 2027-01-31 from the engine; `lateness` = `reason.none`; risk note `note.risk-only` | No error expected |
| A THEN MOVE | A's recommended plan applied | Value left with unreliable suppliers $122,933.50 (= `expected` `move-short.after`); probe finds no new short part; candidate stays (68 lines), `keep` recommended | Any new short part: HALT (condition 4) |
| B: MOVE FIRST | Recommended plan applied to the fresh dataset, then the full order | Same 12 lines moved; value left $122,933.50 after each step; probe finds none after the move and after the order | Any new short part: HALT |
| 48 DAYS LATE (DW-627 edge) | `late_delivery(48)` | PART003 newly short: `move-short` also takes its 5 lines (17 lines); premise `reason.newly-short` names PART003 | No error expected |
| NOTHING SHORT, 60 DAYS | `late_delivery(60, nothing_short(part="PART003"))` | PART003 newly short: `move-short` takes all its lines and is recommended; `keep` loses `recommended` (was the U-207 keep case) | No error expected |
| TWO NEW PARTS | Probe stand-in giving two newly short parts | Both parts' lines move; the reason names the one whose first short day is earliest, then the lower uid | No error expected |
| PART WITH NO WORDS | Newly short part uid that is no key segment, or absent from the catalog | Part words fall back to `move-suppliers.unit.one|many` ("unit"/"units"), never the raw key | Shape fallback (U-194) |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/move_suppliers.py` -- the kind. `_lateness` (174-181) runs the probe (`_delayed` 155-171 on `supply.supply`) and returns only a count; `_worked` (193-239) builds `moved` from `short | parts short today` at 222-225 (the line to widen); `_option` (317-348) sets `premise`/`lateness` (330-338); `_supplier_key` (110-115) is the sibling for the new part-words key; module doc 22-37 and 58-64 state the rule and must follow the change.
- `src/OcuDocket/Text/MoveSuppliers.cls` -- catalog. `option.move-short.reason` (47) keeps its template `{premise}...{lateness}...`; add `reason.newly-short` and the part words; class doc (1-14) lists the keys.
- `src/OcuDocket/Flow/Shape.cls` -- `Lay` (865-876) renders each key parameter by `KeyText` (882-891), which renders an entry with no parameters (doc 876-881: "an entry with one refuses the item"). `OptionsOf` (696-722) renders the reason from `Merged(params, ParamsOf(kind, option.params))`; `RecordTexts` (~544-547) uses `ParamsOf` too. `Renderer.Names(key)` and `Renderer.Has(key)` (`src/OcuDocket/Text/Renderer.cls`) tell whether an entry holds placeholders.
- `python/ocudocket/items.py` -- docstring 40-50 states the key-parameter rule (doc only; no validation change: params already refuse text).
- `python/tests/test_move_suppliers.py` -- support helpers (`tables`, `context`, `named`, `late_delivery`, `nothing_short`, `new_short_parts` 99-105). Tests that pin old behavior: `test_a_delivery_made_48_days_late_...` (339-351, premise NONE) and `test_with_nothing_short_and_a_delivery_made_60_days_late_...` (506-513, keep recommended); the latter goes red under the widened rule (measured).
- `python/tests/test_move_suppliers_plan.py` -- `applied()` (32-45) accepts `set` only; `OTHERS` (28) lacks order short parts (retro F-2); `at_risk`, `context`, `plan_of`.
- `python/tests/test_move_suppliers_catalog.py` -- `shown()`/`rendered()` (78-103) mirror Shape's KeyText; exact key-set test (158-165); reason word-for-word test (254-271).
- `python/tests/test_order_short_parts.py` -- read only: `plan_of` (507-511) gets the plan through `plugins.detect`/`plugins.plan` (so the candidate has its uid); `applied` (514-524) adds create rows by `ocudocket_io.tables.COLUMNS`. Do not import from this held test; restate the helper in the plan test.
- `python/ocudocket_io/tables.py` -- `COLUMNS` (20+): the reader gives every mapped column, a NULL as "" (doc 1-12). A created row must carry every mapped column of its table.
- `src/OcuDocket/Test/Flow/KeyParamTest.cls` -- tier 2 home of the key-parameter rule (fixture catalog `CatalogSource`, `RowOf`/`TextsOf` 47-63); `MoveSuppliersListTest.cls:277` pins the as-installed reason through Shape (unchanged).
- `docs/readme/39-move-suppliers.md` -- line 11 ("moves the lines for the parts that the engine finds short, or short today") and line 27 (the worked third note) claim the old rule.
- `expected/supplied/{2026-12-11,2026-12-14}/move-suppliers.json` -- must not change.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/kinds/move_suppliers.py` -- (1) `_lateness` also returns `new`: for each part short in the delayed supply and not short now, `{part, day: its first short day, units: stop_buying._whole(that day's unmet need)}`, sorted by day then uid; `newShort` and `same` unchanged. (2) In `_worked`, compute the probe before the move sets and add every `new` part to `parts` (one pass). (3) Add `_part_words(part, units)` beside `_supplier_key` (`move-suppliers.<uid lowercase>.one|many`, else `UNIT + .one|.many`). (4) In `_option`, for the recommended `move-short` when the probe finds a new part: `premise` = `keyed(NEWLY_SHORT)` and params `newUnits` (`items.number`), `newPart` (`items.keyed(_part_words(...))`), `newDay` (`items.date`) of the first `new` entry; otherwise exactly as today (no new params). `lateness`, `keep`, notes, figures unchanged. (5) Update the module doc. -- DW-627; U-210 AC 1-3.
- `src/OcuDocket/Text/MoveSuppliers.cls` -- add `"move-suppliers.reason.newly-short"` (text under Design Notes) and, for each of the 16 parts of the supplied dataset, `"move-suppliers.partNNN.one"` and `.many`, each the product table's name unchanged (U-201); update the class doc. -- AC 2.
- `src/OcuDocket/Flow/Shape.cls` -- `Lay`: lay every non-key value; then every key value whose entry is not a held entry of the kind with placeholders, through `KeyText` as now; then each key value of the kind whose entry the catalog holds (`Renderer.Has`) and that holds placeholders (`Renderer.Names`), rendered with `Renderer.Render(key, params)` over what is laid so far (one level); a missing placeholder refuses the item as `Render` does. `KeyText` and the fallback rule are unchanged; update the KeyText/ParamsOf doc comments. -- AC 2 at the served surface (footprint extension).
- `python/ocudocket/items.py` -- docstring only: a key parameter's entry may hold placeholders, filled from the other parameters of the same object (one level). -- keeps the interface doc true.
- `src/OcuDocket/Test/Flow/KeyParamTest.cls` -- add to the fixture catalog one entry with a placeholder and two tests: it is served with the item's typed parameter filled; with that parameter absent the item is refused (as an entry with a missing parameter is today). -- Integration AC.
- `python/tests/test_move_suppliers.py` -- update the 48-day test (premise is `reason.newly-short` with the engine's part, units and day; `move-short` holds the PART003 lines) and the 60-day test (move-short recommended with every PART003 line, keep only `leave-as-is`); add: the fresh item's `move-short` params hold no `new*` name; a two-new-parts case with `mock` on the probe's supply naming the earliest-day part; a part with no words gets the unit words. -- matrix rows 48 DAYS, NOTHING SHORT, TWO NEW PARTS, PART WITH NO WORDS.
- `python/tests/test_move_suppliers_plan.py` -- `applied()` also takes `create` rows in the product row shape (every `tables.COLUMNS` header, "" when not written, instants as `YYYY-MM-DD 00:00:00`, uid as `ID`); add `order_short_parts` to `OTHERS`; add `ApprovalOrderTest` (and a Monday subclass, as `MondayPlanTest` does) running both orders through the plug-ins' own plans: assert the same set of line uids on order ends with the supplier choice, the same value left (`at_risk`, equal to `expected` `move-short.after`), the order A state's `move-short` equal to the as-installed 12 lines (`expected` `move-short.lines|units|value`), and `lateness.new-short` 0 after the recommended move in both orders (A after the move; B after the move and after the order). -- AC 3, DW-627.
- `python/tests/test_move_suppliers_catalog.py` -- `shown()` renders a key whose entry holds placeholders with the scope (one level); add `reason.newly-short` and the part words to the exact key set; render the order A reason word for word with fixed words typed and every value from the engine (part name from the product table, units and day from the delayed `supply.supply`, the rest from `expected/`); every part word equals the dataset's name. -- AC 2.
- `docs/readme/39-move-suppliers.md` -- line 11: the recommended option also moves the lines of any part the lateness check finds would become short; line 27: when the check finds one, the recommended option moves that part's lines too and its reason names the part, the units and the day. No new figure marker. -- AC 1 (README claims only what the kind does).

**Acceptance Criteria:**
- Given the fresh supplied dataset on December 11 and on December 14, when the story ends, then `git diff --exit-code -- expected/` is clean, every move-suppliers figure equals its file, and the recommended reason renders word for word as U-204 approved (existing catalog test and `MoveSuppliersListTest`); otherwise the spec is `blocked` with the diff.
- Given order short parts' full order applied first (both dates), when move suppliers is worked, then `move-short` moves the same 12 line uids as installed, and its reason reads the proposed text with the part name, units and day the engine's delayed supply gives.
- Given both orders of approval on both dates, when the tests run, then both end with the same line uids moved and the same value left with the unreliable suppliers, and after the recommended move the kind's lateness check finds no newly short part; any newly short part found is a `blocked` HALT naming state and part.
- Given an item whose option holds a key parameter with a placeholder, when `OcuDocket.Flow.Shape` serves it on a running instance (`KeyParamTest`), then the sentence is served with the typed parameter filled, and a missing parameter refuses the item (consumer: the move-suppliers recommended reason).

### Review Findings

Code review 2026-12-13 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 31 rows, 12 entries kept, 7 rejected).

- [x] [Review][Patch] `Shape.Lay` filled a placeholder key from the cumulative parameters, not its own object: one level was not enforced (a placeholder key naming another rendered two levels deep or was refused, by key order), the screen path (`OptionsOf`, option alone) and the record paths (`RecordTexts`, `DecisionRowOf`, the Approve answer: item and option) filled from different scopes, and the `Lay`/`items.py` docs claimed otherwise [src/OcuDocket/Flow/Shape.cls:865] — medium, fix-risk low (only `move-suppliers.reason.newly-short` holds placeholders among key targets, and its three parameters sit on the option). Patched: `Lay` renders each placeholder key from the texts of its own object alone; `KeyParamTest` pins both refusals; the Python A1 test asserts the entry's placeholders are all on the option's own parameters.
- [x] [Review][Patch] `HoldsPlaceholders`' kind guard had no test: another kind's catalog entry with a placeholder would be filled instead of served as the fallback (U-194) and no test failed [src/OcuDocket/Flow/Shape.cls:894] — medium, fix-risk low. Patched: `KeyParamTest` serves `shell.header.as-of` with a `date` parameter beside it as the fallback.
- [x] [Review][Patch] `KeyParamTest`'s class doc did not state the placeholder rule its new tests pin [src/OcuDocket/Test/Flow/KeyParamTest.cls:1] — low, mechanical.
- [x] [Review][Patch] `ApprovalOrderTest` compared three properties of the end states, not the states: the two orders' end `PurchaseOrder` and `PurchaseOrderLine` tables are identical (measured, both dates) and now asserted equal [python/tests/test_move_suppliers_plan.py:613] — low, mechanical.
- [x] [Review][Patch] Matrix row A's risk note `note.risk-only` was asserted in no full-order-first test [python/tests/test_move_suppliers_plan.py:604] — low, mechanical.
- [x] [Review][Patch] A condition 4 failure read "1 != 0" without the state or the part: each state now runs under `subTest(state=...)` and asserts the probe's `new` list is empty, which names the part [python/tests/test_move_suppliers_plan.py:621] — low, mechanical.
- [x] [Review][Patch] Module doc: "The words of a part reach a sentence the same way" stood before the supplier paragraph it refers to and left out the unit-word fallback; merged into that paragraph [python/ocudocket/kinds/move_suppliers.py:44] — low, mechanical.
- [x] [Review][Defer] The spine row "Items of step 2a" (amended under U-220) reads "from the same item's typed parameters (never another `key` ...)", while the ruled design fills `{newPart}` from a key parameter of the same object; a later story could "fix" Shape to the literal row and break the A1 reason [ARCHITECTURE-SPINE.md:548] — deferred: medium, planning text is the lead's; suggested wording "from the other parameters of the same object (a typed value or a key without placeholders; never another key with placeholders, never free text: U-81 stands)" (DW-657, routed to this story for the lead's adjudication).
- [x] [Review][Defer] Each own-kind key parameter now costs two more catalog lookups (`Has` and `Names` before `KeyText`'s `Has` and `Render`; `Renderer.CatalogEntries` caches nothing) [src/OcuDocket/Flow/Shape.cls:892] — deferred: low; measured on the review's throwaway stack (step 0 catalogs, 500 calls each): `Has` 0.21-0.27 ms, `Names` 0.21-0.27 ms, so about 0.5 ms more per key parameter laid, against NFR-8's 3 s (DW-658, wontfix-accepted with reopen_if).
- [x] [Review][Defer] Move suppliers is a third catalog with the 16 parts' names (`partNNN.one|many`, spec-forced, U-201) and a third `_part_words`: the unifier of part naming must include it [src/OcuDocket/Text/MoveSuppliers.cls:83] — deferred: occurrence on DW-625 (Story 32.3).
- [x] [Review][Defer] The placeholder key is pinned at tier 2 only through `RecordTexts`; the screen path (`OptionsOf`) serving the real A1 reason is Story 26.3's [src/OcuDocket/Test/Flow/KeyParamTest.cls] — deferred: occurrence on DW-655 (with the `Lay` fix both paths fill from the same object).
- [x] [Review][Defer] A part short today but not horizon-short (PART001 on both dates, measured) that the delayed probe made short would be named "though that part is not short now"; the earlier triage row's premise ("every part short today is in `short`") is false, but no tested state reaches it: PART001 is never newly short for delays of 6 to 90 days, fresh and full-order-first, both dates (measured) [python/ocudocket/kinds/move_suppliers.py:202] — deferred: DW-659, wontfix-theoretical.

Rejected:
- `reason.none` premise branch unreachable (blind, edge): spec-bound, Design Notes decision 5 keeps it; the module doc's `reason.none` sentence is true for `lateness` in state A1.
- Fallback sentence "short by 90 units ... though that part is not short now" names no part (blind): the fallback was in the proposal ruled under veto U-219; no part of the supplied dataset lacks words.
- A part uid that lowercases to `line` or `unit` gets those words (edge): theoretical; the supplied uids are PART001 to PART016 and the fix adds a branch.
- First-day unmet need rounds to 0 (edge): duplicate of the earlier triage row (wontfix-theoretical).
- An instant through a placeholder entry is refused on the record path (verification-gap): theoretical; no placeholder entry takes an `at`, and the fix would thread the record form through `Lay`.
- The refusal test also passes on the code before the change (verification-gap): false as a defect; it pins AC 4's refuse clause, which held before and must still hold; the served test is the discriminating one, and skipping the third pass turns both red.
- The probe lives in the kind, not the engine (auditor, AD-4): false under the reading Story 25.1's review recorded (F31): AD-4 prevents two implementations of one quantity, there is one, and the units and day are `supply.supply` values; the story may add no engine function.

## Spec Change Log

## Review Triage Log

### 2026-12-12 — Review pass
- verdicts: 24 findings — high 0, medium 0, low 19, false 5, maybe-false 0 (1 patched, 1 deferred, 22 rejected; reasons per row)
- findings:
  - `[low]` `[reject]` Blind: option name "Move the lines for short parts and parts short today" understates the widened move — spec-bound: Design Notes decision 6 and U-219 keep the name (by-design; reopens only by spec amendment).
  - `[low]` `[reject]` Blind and Edge: reason names only the first new part when several are newly short — spec-bound: Design Notes decision 3 (earliest first short day, then lower uid); by-design.
  - `[low]` `[reject]` Blind and Edge: a first-day unmet need under half a unit renders "0" — theoretical: the kind's every unit figure uses `stop_buying._whole` and the supplied needs are whole units (U-200); wontfix-theoretical, real only with fractional bill-of-materials quantities.
  - `[low]` `[defer]` Blind, Verification-gap and Intent: the served sentence for the real `reason.newly-short` entry (date and key placeholders through the real Shape) is covered only by a Python mirror plus the synthetic `KeyParamTest` kind — the spec assigns the served check to Story 26.3 (A-2); deferred, see frontmatter.
  - `[false]` `[reject]` Blind: key-parameter guard loosened for every kind — spec-bound (Design Notes decision 1, veto U-220, spine row "Items of step 2a"); no other kind's catalog holds a placeholder key (`ShapeTest` and `KeyParamTest` green on the stack).
  - `[false]` `[reject]` Blind: JSON key order makes pass 3 unstable — pass 3 reads only what passes 1 and 2 laid, never another placeholder key, so key order cannot change the text; a placeholder key that names another is refused, as the doc comment says (one level).
  - `[low]` `[reject]` Blind: 32 part-word keys copy the dataset's names, `.one` equals `.many` — spec-bound (the Tasks name 16 parts and U-201, "the product table's name unchanged"); an unknown part falls back to the unit words.
  - `[false]` `[reject]` Blind and Edge: `applied()` silently drops create fields not in `COLUMNS` — a patch to assert failed: the order short parts plan writes `orderValue`, which the reader does not map (the held test's `applied` skips it the same way); reverted, suite green.
  - `[low]` `[reject]` Blind: `plugin_plan` hard-codes the scan steps, the two-new-parts test assumes six horizon days and a `given is data` identity — works on the supplied data and fails loudly otherwise; self-contained and falsifiable (Verification-gap agrees).
  - `[low]` `[reject]` Blind and Edge: "one pass is enough" is tested only on the supplied dataset — the proof is in Design Notes and the module doc; a second probe is condition 4's HALT test (both orders, both dates).
  - `[low]` `[patch]` Blind: `_lateness` indexes `found["parts"][part]` three times in one long literal — rewritten as a loop with a local `first`; no behavior change, tests green.
  - `[low]` `[reject]` Blind: long lines in doc comments — cosmetic; `ci/static-checks.sh` has no line limit and the file already carries long lines.
  - `[low]` `[reject]` Edge: a new part could also be short today, so "not short now" would be untrue — theoretical (inference): short today needs due lines above shippable stock, which the horizon supply sees on the as-of day, so every part short today is in `short` and cannot be new.
  - `[false]` `[reject]` Edge: `shortDays[0]` or the day key missing — `after` is built from parts whose `shortDays` is non-empty, and `days` holds every day of the window.
  - `[low]` `[reject]` Edge: a filled key that names another filled key renders with stale or absent text — outside the one-level rule the spec states and the doc comment says; the item is refused on a missing placeholder.
  - `[low]` `[reject]` Edge: the same name filled in both objects leaves the first object's text while the second's keys render — only matters for placeholders naming a filled key, outside one level.
  - `[false]` `[reject]` Edge: the "one pass" claim only tested on the dataset — duplicate of the Blind row above.
  - `[low]` `[reject]` Verification-gap: no non-empty guard in the either-order lines test — the A-state test pins the 12 as-installed uids and the `at_risk` equality, so an empty pair cannot pass.
  - `[low]` `[reject]` Verification-gap: AC 1's as-installed reason has no mutation of its own — pinned by the existing catalog word-for-word test and `MoveSuppliersListTest`, unchanged and green; the new-parameters mutation covers the item.
  - `[low]` `[reject]` Verification-gap: the two-new-parts stand-in feeds fabricated parts to any other `supply.supply` call — `candidate()` makes no other call on other tables; coupling noted.
  - `[low]` `[reject]` Verification-gap: pass order beyond one level — duplicate of the Edge row.
  - `[low]` `[reject]` Intent: the Python mirror and simulated post-order tables stand in for the served surface — the spec scopes the served A1 sentence on a stack to Story 26.3; duplicate of the deferred row.
  - `[low]` `[reject]` Intent: no literal 90, PART004 or 2027-01-31 asserted — spec-bound: tests read stated figures from the engine and `expected/` (the reference-figure harness refuses a typed figure).
  - `[low]` `[reject]` Intent: several new parts name one part — duplicate of the second row.

## Design Notes

**Measured (plan stage, 2026-12-12)**, tier 1, CSV reader (`support.tables()`), settings default (minimum days 21), engine functions as the kind calls them; order short parts' plan through `order_short_parts.detect`/`plan` with its creates added as rows with every mapped column (`ocudocket_io.tables.COLUMNS`, "" for NULL); a prototype of the widened rule patched over `_worked`. Scratch scripts (not committed): `<tmp>/claude-501/s/251290080426/scratchpad/e26/measure/measure.py` (`--widen` for the new rule) and `patch.py`, run from `python/` with `PYTHONPATH=. python3.12 -B`.

| State (Dec 11 = Dec 14 except the order's units) | Today's rule | Widened rule |
| --- | --- | --- |
| As installed | 12 lines, 2,302 units, $8,233.00; after $122,933.50; probe new 0 | identical |
| A1: full order applied | 4 lines (PART001), 1,063 units, $2,657.50; after $128,509.00; probe: PART004 short 90 on 2027-01-31 (6 days late) | 12 lines, 2,302, $8,233.00 (same uids as installed); after $122,933.50; probe still reports PART004 (before the move) |
| A2: then recommended move | left $128,509.00; probe: PART004 newly short | left $122,933.50; probe new 0 |
| B1: move first | 12 lines moved; left $122,933.50; probe new 0 | identical |
| B2: then full order (same units) | left $122,933.50; probe new 0 | identical |
| Line uids on order moved, A vs B | 4 vs 12 (PurchaseOrderLine rows whose supplier changed: 6 vs 17) | 12 vs 12 (17 vs 17), equal sets |

- The prototype ran the 197 move-suppliers, catalog, README and reference-figure tests: only `EdgeTest`/`EdgeMondayTest.test_with_nothing_short_and_a_delivery_made_60_days_late_...` went red (it pins keep as recommended, which the widened rule changes by design). `test_every_figure_of_the_kind_equals_the_expected_file` stayed green: condition 1 holds (measured). `order_short_parts.detect` gives the same deadline and money at risk after either move plan (2026-12-14/$145,311.08; 2026-12-18/$130,935.12), so adding it to `OTHERS` holds.
- **One pass suffices (proof, and measured).** `supply.simulate` works each part from that part's own lots, need and arrivals only, and a move keeps every moved line's dates (plan doc: "the engine's lines on order are the same before and after"). After the widened move, a part with lines still at the unreliable suppliers has the same delayed arrivals in the next probe as in this one, so it is newly short only if it already was (and then all its lines moved); a part whose lines all moved has no delayed arrival, so it is short only if it is short now. No finite iteration is needed; condition 4 cannot arise from the rule (it is still tested).

**The new public text (veto item; Public text proposed).** Catalog key `move-suppliers.reason.newly-short` in `OcuDocket.Text.MoveSuppliers`, served as the `{premise}` of `move-suppliers.option.move-short.reason` only when the probe finds a newly short part:

> `If these suppliers deliver as late as the worst lateness on record, the need runs short by {newUnits} {newPart} on {newDay}, though that part is not short now, so its lines move too. `

Rendered in state A1 (both dates; values from the engine): "If these suppliers deliver as late as the worst lateness on record, the need runs short by 90 Gingerbread Cookies (10 ct) on Sunday, January 31, 2027, though that part is not short now, so its lines move too. Moving all lines leaves fewer lines late (about 2 against about 26), but the other 68 lines are for parts that are not short. This option moves $8,233.00 of orders, against $131,166.50 for all lines." Part words `move-suppliers.part001.one|many` ... `part016.one|many`: each the dataset's name (e.g. "Gingerbread Cookies (10 ct)"), as `order-short-parts.partNNN.one|many` do. Fallback (unknown part): "... short by 90 units on ...". The part name follows the number so that the unit fallback reads correctly and no verb agrees with it.

**Decided in-stage:**
1. *How the reason carries units and a day.* Item parameters may not be text, a key parameter renders with no parameters, and `count`/`date` never render empty, so a state-dependent sentence with engine numbers cannot be built from today's parts without changing the as-installed template. The one-level extension of `Shape.Lay` (a held catalog entry with placeholders, filled from the same object's typed parameters) keeps the template and the as-installed item byte-identical. Rejected: always-present `{n}` placeholders (change the U-204 text); moving the numbers to a fact or note (the owner asked for the reason).
2. *Part words, not a name key.* A `.name` key falls back to `subject.fallback` "A supplier", which would misname a part; `.one|.many` keys fall back to the unit words, as order short parts' part words do (U-201, U-194).
3. *Several newly short parts:* every one's lines move; the reason names the one whose first short day is earliest, then the lower uid. Units are that day's unmet need in whole units (`stop_buying._whole`, as every unit figure of the kind).
4. *U-207 kept literally:* in A1 `premise` is the new sentence and `lateness` stays `reason.none`, although the widened rule makes ", so their lateness creates no short part" true (proof above). Alternative for the veto reviewer: keep the clause in that state.
5. *keep's premise* code is unchanged; with the widened rule `keep` is recommended only when the probe finds nothing (a newly short part always has a line at an unreliable supplier), so its `reason.none` branch is unreachable. The 60-day test is updated, not deleted.
6. *The option name stays* "Move the lines for short parts and parts short today". In A1 it moves a part that is neither short nor short today; the AC stands with it because the reason names that part. Flagged for the veto list.
7. *Created rows* carry every mapped column with "" for NULL and instants as the reader gives them, the shape `ocudocket_io.tables` reads back from the instance (AD-21 reader agreement).

**Needs planning change (the lead applies; mockups untouched):** `prd.md:373` -> `| Move suppliers | Move the lines for short parts, for parts short today and for any part that the lateness check finds newly short (a part that is not short now but would be if the unreliable suppliers delivered as late as the worst lateness on record). This is a fixed policy: only those lines can add to a shortfall. [AMENDED 2026-12-13, Story 26.0, U-210] | Settled. |`. Other live copies found: `prd.md:451` (FR-17 option list), `epics.md:69` (FR-17 summary) and PRD `addendum.md:274` (option row) name the option, not the policy: no change. `prd.md:454` and `epics.md:6771` (the risk note) state the as-installed fact, which still holds: no change. The spine holds no copy.

**Footprint extensions:** `src/OcuDocket/Flow/Shape.cls`, `src/OcuDocket/Test/Flow/KeyParamTest.cls`, `python/ocudocket/items.py` (docstring). None is held or contended (`held-files.txt`, 2026-12-12).
**Lead attention, held list:** `held-files.txt` lists Story 26.0's own files (`move_suppliers.py`, `MoveSuppliers.cls`, `39-move-suppliers.md`, the move-suppliers tests, tier 2 classes, `ci/tier3/move-suppliers.test.sh`, both `move-suppliers.json`). Measured 2026-12-12: no live branch (`origin/OCD-epic18|19|27|32`) nor worktree head or working tree changes any of them (three-dot diff against `origin/feature/OCD_OcuDocket_Build`, which now holds Epic 25). The entries look stale; refresh it (`held.sh`) before implement, which edits them under common.md's Story 26.0 footprint.

**Architecture decisions:** AD-1 (pure core: no clock, no `iris`), AD-4 (supply, short today, the probe's delay from the kind's own `_delayed`; no engine function added), AD-15 (keys and numbers only; units and the day formatted by `OcuDocket.Text`; one renderer), AD-21 (`expected/` unchanged; tests read it), AD-22 (tier 1 rule tests; tier 2 for the Shape rule), AD-27 (one candidate `move-suppliers__all`, same option ids), AD-28 (no contract, API or web change; Shape stays the one class), AD-11 (plans stay `set` only). Siblings named (U-214, checked against AD-15, AD-28): `_supplier_key` for `_part_words`; `order_short_parts._part_words` and its catalog part words (AD-15); `test_order_short_parts.applied` for the create rows (AD-21); `Shape.Lay`/`KeyText`, extended not copied (AD-15, AD-28).
**Integration ACs:** consumer `OcuDocket.Flow.Shape` serves the extended key parameter (`KeyParamTest`, tier 2); the A1 reason served on a stack is Story 26.3's (A-2). **Consumes:** `ocudocket.engine.supply.supply`, `today.parts_short_today`, `order_short_parts.plan` (tests only). **Consumed-by:** Story 26.3 (both approval orders at tier 2 and the Monday journey).
**Ledger:** DW-627 is addressed by the `_worked` widening and `ApprovalOrderTest` (Tasks 1 and 7).
**Release-readiness:** DW-624 (Epic 32) changes only the cautious option; this story uses only `full-order`.

### Lead rulings at the spec gate (2026-12-13)
- **Shape key parameter with placeholders (Design choice 1):** ruled keep (veto U-220). The spine Conventions row "Items of step 2a" now says it, with `[AMENDED 2026-12-13, Story 26.0, runner ruling under U-194's conditions (veto U-220)]`. `OcuDocket.Flow.Shape`, `KeyParamTest.cls` and `python/ocudocket/items.py` are not held or contended (held-files.txt refreshed 2026-12-13: the move-suppliers files it listed came from a transient worktree state and are gone); edit them as Tasks say.
- **Public text (U-210 condition 2):** the proposed `move-suppliers.reason.newly-short` wording and the kept choices (clause hidden as ruled under U-207; option name kept) are veto item U-219. Implement the wording exactly as proposed above.
- **PRD 4.4:** the lead applied the row at `prd.md:373` with `[AMENDED 2026-12-13, Story 26.0, U-210]`. No other live copy changes.
- **Held-file note:** `python/ocudocket/kinds/order_short_parts.py` and its tests ARE held by Epic 32 (Story 32.2 leaves out the cautious option): import and read them only.

## Verification

All commands run from the working directory, each in one foreground call with `timeout: 600000`; `TMPDIR` and `OCD_STACK_ROOT` set to the session scratchpad.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_move_suppliers tests.test_move_suppliers_plan tests.test_move_suppliers_catalog tests.test_readme_move_suppliers tests.test_reference_figures tests.test_order_short_parts tests.test_items` -- expected: OK.
- (loop) `git diff --exit-code -- expected/` -- expected: exit 0 (condition 1; a diff is a `blocked` HALT).
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: exit 0.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0, no FAIL/ERROR (a DW-578 flake is noted, not fixed).
- (once) `bash ci/static-checks.sh` -- expected: rc 0.
- (once) `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web python/ocudocket/kinds/order_short_parts.py src/OcuDocket/Text/OrderShortParts.cls src/OcuDocket/Test/Ops/FigureGateTest.cls ci/readme.py` -- expected: empty.
- (once) One throwaway stack (`docker compose ls -a | grep ocd-epic-26` empty first; `bash ci/stack.sh up --name s260`, `OCD_STACK_CAP=8` on that call only if refused): `OcuDocket.Test.Flow.KeyParamTest` alone first, then `OcuDocket.Test.Flow.ShapeTest` and `OcuDocket.Test.Flow.MoveSuppliersListTest` (Shape regression and the as-installed reason), one class per call as `ci/tier.sh` runs it; then `bash ci/stack.sh down --name s260` -- expected: each total equals its Test methods, 0 failed; no `ocd-epic-26` project left.

**Shared surfaces:** the move-suppliers catalog key set (`test_move_suppliers_catalog` exact set, `ci/catalogs.py`); Shape's key-parameter rule (`KeyParamTest`, `ShapeTest`, every kind's served sentences; the other kinds' python KeyText mirrors stay valid since no other entry holds a placeholder); `expected/.../move-suppliers.json` (unchanged, pinned by `FigureGateTest` and the reference-figure harness; no grant needed); `OTHERS` in the plan test; the README part (`ci/readme.py`). Every test added or changed passes on a fresh environment, in either order.

**Mutations to demonstrate (Rule 19), one per AC:** revert the widening (drop the `new` parts from `parts`) -> `ApprovalOrderTest` red (4 vs 12 lines; value left differs); premise back to `reason.none` in A1 -> the catalog A1 reason test red; take the units from the horizon short instead of the first short day's (or swap day) -> the A1 params test red; skip the third pass in `Shape.Lay` -> `KeyParamTest` placeholder test red; add the `new*` params to the as-installed item -> the fresh-params test red (condition 1 at the item; the figures stay pinned by the existing `test_every_figure_of_the_kind_equals_the_expected_file`).

**Mutations demonstrated (Rule 19; each applied, observed red, reverted byte-identical):**
- AC 1 (as-installed unchanged) -- mutation: add the `newUnits` parameter to every option of the as-installed item (`_option`) -> `test_the_fresh_item_holds_no_new_short_parameter_on_any_option` red (Friday and Monday). The figures and the reason text stay pinned by `test_every_figure_of_the_kind_equals_the_expected_file`, the catalog reason test and `MoveSuppliersListTest` (all green, `expected/` diff clean).
- AC 2 (order A reason and lines) -- mutation: premise `reason.none` in place of `reason.newly-short` in `_option` -> `test_the_reason_of_the_recommended_option_names_the_newly_short_part_with_its_units_and_day_from_the_engine` red (both dates). Mutation: take the units from the part's unmet need at the horizon (`found["parts"][part]["short"]`) instead of the first short day's -> `test_a_delivery_made_48_days_late_adds_a_short_part_whose_lines_move_too_and_the_reason_names_it` and the two-new-parts test red (the A1 figures alone do not tell the two apart on the supplied data: PART004's horizon need equals its first day's).
- AC 3 (either order of approval) -- mutation: drop the lateness `new` parts from `parts` in `_worked` (the old rule) -> `ApprovalOrderTest` red on both dates (`test_after_the_full_order_...`, `test_both_orders_of_approval_end_...`, `test_the_candidate_stays_...`: 4 lines against 12, the value left differs).
- Integration AC (Shape serves a key entry with placeholders) -- mutation: skip the third pass in `Shape.Lay` (`For each = 0:1:-1`) on a throwaway stack -> `OcuDocket.Test.Flow.KeyParamTest` red on both new tests (6 methods, 2 failed); reverted, stack reloaded, 6 of 6 green.

**Mutations observed by QA (Rule 19, 2026-12-12; each applied to the build commit, run, observed red, restored with `git checkout -- <file>`, `git status --short` empty after each; Python mutations on the module sets named, the Shape mutation on one throwaway stack):** (QA)
- AC 1 (as-installed reason unchanged; U-210 condition 1) -- mutation: `Only the lines for short parts and parts short today can add to a shortfall. ` in `MoveSuppliers.cls` reworded ("add to the shortfall") -> `test_the_reason_of_the_recommended_option_states_the_three_points_of_the_ruling_word_for_word` and `test_the_record_texts_and_the_keep_option_say_what_the_option_does` red (`tests.test_move_suppliers_catalog`). Second mutation: `params["newUnits"] = items.number(0)` on every option of the fresh item -> `test_the_fresh_item_holds_no_new_short_parameter_on_any_option` red (Friday and Monday). `git diff --exit-code -- expected/` clean before and after; `test_reference_figures` green with the build.
- AC 2 (order A: same 12 lines, the reason names part, units and day from the engine) -- mutation: premise `reason.none` in place of `reason.newly-short` in `_option` -> `test_the_reason_of_the_recommended_option_names_the_newly_short_part_with_its_units_and_day_from_the_engine` red (both dates), plus `ApprovalOrderTest.test_after_the_full_order_the_recommended_option_moves_the_lines_it_moved_before_the_order` (both dates), the 48-day and 60-day edge tests. Second mutation: units from the part's horizon need (`found["parts"][part]["short"]`) instead of the first short day's -> `test_a_delivery_made_48_days_late_adds_a_short_part_whose_lines_move_too_and_the_reason_names_it` (Friday and Monday) and the two-new-parts test (error) red; the A1 catalog test does not separate them on the supplied data (PART004's horizon need equals its first day's), as the implement note says.
- AC 3 (either order of approval ends the same) -- mutation: drop the lateness `new` parts from `parts` in `_worked` (the old rule) -> `ApprovalOrderTest` and `ApprovalOrderMondayTest`: `test_after_the_full_order_...`, `test_both_orders_of_approval_end_with_the_same_lines_...` and `test_the_candidate_stays_with_the_other_lines_and_keep_recommended_after_the_move_in_either_order` red (6 failures).
- AC 3 stop case (U-210 condition 4: a newly short part after the move is a HALT, so the assertion must be able to fail) -- mutation: the plan skips the lines of PART004 -> `test_both_orders_of_approval_end_with_the_same_lines_...` red on the value left (128509.00 against 122933.50) on both dates; and mutation: the figure `lateness.new-short` reports one more than the probe finds -> `ApprovalOrderTest.test_both_orders_of_approval_end_...` and `test_the_fresh_dataset_moves_the_lines_and_the_value_of_the_file` red (`1 != 0`, both dates), so the `new_short == 0` assertions run and can fail.
- Integration AC (Shape serves a key entry with placeholders; a missing parameter refuses the item) -- mutation: `For each = 0:1:filled.%Size() - 1` in `Shape.Lay` replaced by `For each = 0:1:-1` (the third pass skipped), stack reloaded -> `OcuDocket.Test.Flow.KeyParamTest` red (`TestAKeyWhoseEntryHoldsPlaceholdersIsServedWithTheTypedParametersOfTheSameObject` and `TestAKeyWhoseEntryHoldsAPlaceholderWithNoParameterRefusesTheItem`); restored, stack reloaded: `KeyParamTest` 6 of 6 and `ShapeTest` 33 of 33 green (one class per session call). Stack `qa260` torn down; `docker compose ls -a | grep ocd-epic-26` empty.

**Mutations observed by code review (Rule 19, 2026-12-13; Python mutations applied to `move_suppliers.py` from a scratchpad copy and restored with `cp`, sha1 identical after each; the Shape mutants loaded from scratchpad copies into one throwaway stack, `cr260`, never written to the tree):** (CR)
- Integration AC, one level from the same object (`Shape.Lay` renders a placeholder key from its own object's texts) -- mutation: `Render(..., own)` replaced by `Render(..., params)` (the build's cumulative scope) -> `KeyParamTest.TestAKeyWhoseEntryHoldsPlaceholdersTakesOnlyItsOwnObjectOneLevelDeep` red on both asserts (an item-level `n` filled the option's entry; a key naming another placeholder key was served two levels deep).
- Integration AC, U-194 kind guard on the new path -- mutation: the first line of `Shape.HoldsPlaceholders` (the `<kind>.` prefix check) deleted -> `KeyParamTest.TestAKeyOfAnotherKindWhoseEntryHoldsAPlaceholderIsServedAsTheFallback` red ("Data as of ..." served). Real `Shape.cls` loaded again: `KeyParamTest` 8 of 8 (fresh stack, first class, and after the restore), `ShapeTest` 33 of 33, `MoveSuppliersListTest` 3 of 3, `ShortTodayListTest` 3 of 3; stack `cr260` torn down.
- AC 3, either order (`ApprovalOrderTest`, now also the end `PurchaseOrder`/`PurchaseOrderLine` tables and `subTest(state=...)`) -- mutation: the lateness `new` parts dropped from `parts` in `_worked` -> 6 failures across `ApprovalOrderTest` and `ApprovalOrderMondayTest` (4 against 12 lines, the chosen-supplier sets differ, 76 against 68 lines left). Mutation: `_lateness` reports PART004 as new when it finds none -> `test_both_orders_of_approval_end_...` red in each of the three states, the message naming the state and `{'part': 'PART004', 'day': '2027-01-31', 'units': 90}` (condition 4 names state and part).
- AC 2, matrix row A's risk note -- mutation: the risk note always `note.risk` -> `test_after_the_full_order_the_recommended_option_moves_the_lines_it_moved_before_the_order` red on both dates.

## Implementation Notes (Story 26.0)

Decided in-stage, none beyond the spec: `_lateness` returns the first new part's day from `shortDays[0]` and its units from that day's `short` (`stop_buying._whole`); `Shape.Lay` renders a placeholder key over what is laid so far (the non-key values, then the plain keys, then earlier placeholder keys of the same object), and `HoldsPlaceholders` is its test (held entry of the kind with at least one `Names`). The part words of all 16 parts of the dataset carry the product table's name for both `.one` and `.many` (U-201; the spec names it "unchanged"). `ApprovalOrderTest` lives in `python/tests/test_move_suppliers_plan.py` with `plugin_plan` and `after_full_order` as module helpers (the catalog test reuses them for order A). Footprint extensions: `src/OcuDocket/Flow/Shape.cls`, `src/OcuDocket/Test/Flow/KeyParamTest.cls`, `python/ocudocket/items.py` (docstring), as the spec lists them. Tier 2 run on one throwaway stack (`s260`, torn down): `KeyParamTest` 6/6, `ShapeTest` 33/33, `MoveSuppliersListTest` 3/3. U-210 conditions 1 and 4: `git diff --exit-code -- expected/` clean, the as-installed reason renders word for word as before, and the lateness check finds no newly short part after the recommended move in any tested state (A after the move, B after the move and after the order, both dates).

## Auto Run Result

Status: done
Blocking condition: none

**Change:** the recommended `move-short` option also moves the lines of every part the lateness check finds newly short (one pass); in that state its reason names the part, the units and the day (new catalog key `reason.newly-short` and 16 part-word pairs), through a one-level extension of `OcuDocket.Flow.Shape.Lay` (a kind's key parameter whose entry holds placeholders is filled from the same object's parameters). As installed nothing changes: `git diff --exit-code -- expected/` is clean and the reason is word for word as U-204.

**Files:** `python/ocudocket/kinds/move_suppliers.py` (probe returns `new`, widened `_worked`, `_part_words`, `_option` premise and `new*` params), `src/OcuDocket/Text/MoveSuppliers.cls` (catalog), `src/OcuDocket/Flow/Shape.cls` (`Lay`, `HoldsPlaceholders`), `src/OcuDocket/Test/Flow/KeyParamTest.cls` (two tests), `python/ocudocket/items.py` (docstring), `docs/readme/39-move-suppliers.md`, `python/tests/test_move_suppliers.py`, `python/tests/test_move_suppliers_plan.py` (`ApprovalOrderTest`), `python/tests/test_move_suppliers_catalog.py`.

**Review:** 24 findings: 1 patched (`_lateness` readability), 1 deferred (served sentence of the real item on a stack, Story 26.3), 22 rejected with reasons in the triage log. Follow-up review recommended: false (no patched high or medium).

**Verification:** loop command (7 test modules) OK, 374 tests; `expected/` diff clean; `ci/catalogs.py check` and `ci/tests/catalogs.test.sh` OK; `ci/tests/python-unit.test.sh` rc 0, 1720 tests; `ci/static-checks.sh` rc 0; held-file and engine diff-stat empty; one throwaway stack (torn down): `KeyParamTest` 6/6, `ShapeTest` 33/33, `MoveSuppliersListTest` 3/3. U-210 conditions 1 and 4 held in every tested state. Residual risk: the served A1 sentence is verified only through the Python mirror until Story 26.3.
