# Epic 13 Context: The shipping rule decision

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Add the `shipping-rule` decision kind: Sam sees the stock that is not expired but expires within the current minimum days (the 3-week rule, 21 days), and chooses to keep the rule or relax it to 14, 7 or 0 days ("pack until expiry"), each lower option stating what it saves from expiring unused by the horizon and the shelf life it leaves stores. Keeping the rule is recommended, and it records the choice and changes nothing; a lower option changes the minimum days setting, which then drives every dependent figure until changed again. It is one of the two step 2a decisions on the list, and the guide names it last because its recommended option changes nothing.

## Stories

- Story 13.1: Raise the shipping rule decision with what each minimum days saves
- Story 13.2: Apply the chosen minimum days, or keep the 3-week rule

## Requirements & Constraints

- Condition: stock will expire unused by the horizon under the current minimum days, and a lower minimum days would save some of it. One candidate, uid `shipping-rule__all`.
- Deadline: the first day after the as-of date on which a lot leaves shippable stock (Saturday, December 12 as of December 11). Money at risk: the value a minimum days of 0 would save ($96,135.00). Group "this week"; with steps 0 to 2a the list is stop buying, then shipping rule.
- Main figure (December 11, minimum days 21): 54 lots, 64,569 units, 52.6% of stock on hand. Expired stock is not in it and is shown separately; counting both, 56.7% ((5,091 + 64,569) / 122,783). A share shows its two counts. December 14: 55 lots, 65,426 units, 53.3%.
- Options, in this order and the same words so they compare line by line:
  - Keep 21: recommended, cautious and leave-as-is at once; no amount; never asks; short form "Keep the 3-week rule"; reason computed with its numbers.
  - 14 days: saves 5,906 units, $31,661.00, leaves stores 10 days. 7 days: 11,689 units, $61,855.00, 3 days. 0 days: 18,129 units, $96,135.00, none. December 14: 14 days saves 5,776 units, $31,636.
  - Each lower option's amount is what it saves, so it asks first; agree label "Agree to 14 days: saves $31,661.00" and likewise.
  - Shelf life left = minimum days less the longest delivery to a store on record (4 days).
- Assumption notes beside the figures they affect: savings rest on the demand forecast; the contest states the 3-week rule as given; no minimum days saves the rest of the expiring stock ($477,063.00 as of December 11).
- Rows behind the main number: the lots the module names, with part, units, value and expiry date, total first, rows adding to it, plain names, as-of date carried.
- Title "Keep or relax the 3-week shipping rule".
- Whole-dollar savings (owner answer U-134, 2026-12-08): the README, the screen and every PRD-derived text quote the engine's figures as the screen shows them ($31,661.00 and $96,135.00); the expected files hold the engine's own values, and a test checks that they declare the savings names in `ROUNDED`.
- Approve a lower option: one set row on the `OcuSetting` record of the minimum days, applied by the executor; all or nothing (a forced failure puts the setting back to 21). The command reloads the context before its recompute; at 14 days shippable stock goes 53,123 → 70,248 units, and the pack-first list and the eighth KPI show their 14-day values in the same command where those plug-ins are loaded (check reads only loaded plug-ins' `expected/` files).
- Keep: nothing changes; the answer reads "Recorded. You kept the 3-week rule. Nothing was changed." followed by the remaining-decisions sentence; the decision is settled and logged.
- Once settled (any option), the decision does not come back before a reset, even if the minimum days is later set back to 21 through Settings or a test plan and its condition holds again. There is no Undo; Settings is the way back from a relaxed rule.
- Tests: tier 1 against `expected/` for both dates; tier 2 forced-failure put-back; tier 3 Approve on a fresh list. The README file for the kind describes the decision and its figures, and the README check finds them equal to `expected/`.

## Technical Decisions

- A kind story adds only: the module `python/ocudocket/kinds/shipping_rule.py` (`KIND = "shipping-rule"`, `STEP = "2a"`, `detect`, `plan`), a catalog class, a declaration class (issue KPI subclassing `OcuDocket.Ops.CandidateKpiDeclaration`, Epic 9's pattern), `expected/supplied/<date>/shipping-rule.json`, a `docs/readme/` file, and tests. It adds nothing to `OcuDocket.Api` or `README.md`; the shared files Epic 13 changed are listed as footprint extensions under orchestrator grants (items.py, Flow/Approve.cls, contract example values for U-134).
- Every quantity comes from the engine (`python/ocudocket/engine/stock.py`, `supply.py`: expiring within, shippable stock, expires unused per minimum days, savings, shelf life left, deadlines). A kind adds no engine function. The engine's step 2a figures are already in `expected/supplied/<date>/step-2a-engine.json` (`supply.saves.*`, `supply.shelf-life-left.*`, `decision-order.shipping-rule.*`); the kind's own expected file is the only place its tests read its figures.
- `detect(tables, context, readings)` knows no clock, state or file; it reads the minimum days from the context, and returns items of the `ocudocket.items` interface (money as two-place decimal strings, no floats, `text` only in row cells). The plug-in contract is the docstring of `python/ocudocket/plugins.py`.
- `plan(tables, context, candidate, option)` returns an ordered change plan of single-row operations, computed at command time, never stored; keep returns no rows. Only the executor applies plans, journaling before-state and putting back in reverse on failure. The minimum days lives in the product as custom data (`OcuSetting`, key `minimum-days`, default 21 from `src/OcuDocket/Ops/MinimumDaysSetting.cls`).
- A command that writes a setting reloads the context before it recomputes. The candidate writer alone sets states; settled, withdrawn or failed candidates are never rewritten before a restore.
- Catalog keys follow `<kind>.<thing>.<part>` (decision title, rows label, per option name, agree, progress, record, and short and reason for the recommended one; optional `.option.<id>.result` for the Approve answer sentence).
- Worked example of a kind with a plan: Epic 10's test-only kind and job in `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` and the `OcuDocket.Test.Flow` executor and Approve tests.

## UX & Interaction Patterns

- The three lower options state what each saves and the shelf life it leaves, in the same order and words. Large-amount step applies to the lower options. The keep result notice is the "Recorded… Nothing was changed." form; the guide names this decision last.
- Settings shows the same four values with "Saves" and "Shelf life left for stores" (21: "Nothing", "17 days"; 0 carries "pack until expiry"), so the decision's and Settings' figures must agree.

## Cross-Story Dependencies

- Builds on Epics 2 and 9 (engine, items, deadline order), Epic 10 (executor, decision log, Approve) and Epic 11 (decision list, opened decision). Story 13.2 depends on 13.1's module and catalog.
- Epics 12, 14 and 15 are built in parallel worktrees: no real kind is merged yet. The pack-first list (Epic 15) and the eighth KPI and Settings (Epic 16) are checked in 13.2 only where loaded. Epic 19's guide route needs this epic.
- Open Epic 10 retro item: press record fields (stated effect, sentence, moved figures) have unmeasured length limits; keep the served effect and sentence short.
