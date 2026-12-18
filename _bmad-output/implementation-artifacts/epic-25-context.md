# Epic 25 Context: The "move suppliers" decision

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 25 adds the build step 3 decision kind `move-suppliers`. With it, Sam can move purchase order lines that are on order away from suppliers whose on-time share is below a set share, which cuts the risk of late deliveries for the parts that need them. Approving puts each moved line with the supplier the "order short parts" decision would choose, so the value on order with unreliable suppliers falls by the option's amount. The kind and its Approve are built. What remains is a burn-down: proof that a move rewrites no supplier's delivery record, a README sentence that says so, and a fix for an unreliable tier 2 test base.

## Stories

- Story 25.1: Raise "move suppliers" with the unreliable-supplier setting (done)
- Story 25.2: Approve a move: change the supplier on the moved lines (done)
- Story 25.3: Epic 25 burn-down

## Requirements & Constraints

**In place from Stories 25.1 and 25.2 (keep true):**

- **Setting:** "On-time share below which a supplier is unreliable", 75%, set at install, not changeable on the screen.
- **Candidate (supplied dataset):** one, uid `move-suppliers__all`, naming Golden Oven Bakery (on time for 186 of 292) and Prairie Crunch Snacks (159 of 267). Every moved line goes to SUP-0006 (262 of 269). Money at risk is $131,166.50.
- **Options** (same figures as of December 11 and December 14):

| Option | Lines | Units | Value moved | Expected late, of all 80 lines |
| --- | --- | --- | --- | --- |
| `move-short` (recommended): lines for short parts and parts short today | 12 | 2,302 | $8,233.00 | About 26 |
| `move-all`: all lines | 80 | 20,668 | $131,166.50 | About 2 |
| `keep`: leave as is | 0 | 0 | none | About 30 |

- After Approve, the value on order with unreliable suppliers is $122,933.50 for `move-short` and $0.00 for `move-all`. Only `move-all` asks first (large amount, $10,000 or more).
- On a failure partway, every order and line is put back and the action is logged as failed.

**For Story 25.3:**

- **The owner kept the move plan (U-209), on two conditions.** The plan itself does not change.
  1. **Proof on a stack (`DW-628`, tier 2, step `3` on).** With the product's cube synchronization run before and after, apply `move-short` and, from the same start, `move-all`. After each, every supplier's delivered and on-time counts are unchanged, and so is every shipment and every shipment line. If anything moves, stop the story and report the measurement. Do not loosen the test or change anything to make it pass.
  2. **README (`DW-629`).** In the kind's README part, where it says what Approve changes, one plain sentence says that an order whose supplier changes may also hold lines the earlier supplier already delivered, and that those deliveries stay recorded against that supplier. The README check must pass.
- **Test base fix (`DW-597`).** `Press` in `OcuDocket.Test.Flow.DecisionPlanCase` must list the record only once the issue's analysis waits for its choice, the condition the reconciler uses.
  - Prove it with a test that fails on the old order of calls. A longer settle or a retry is not a fix.
  - `OcuDocket.Test.Flow.ApproveTest` has its own `Press`. If its way of listing and pressing has the same fault, fix it with the same kind of proof.
  - `DW-597` states which recorded occurrences the fix covers: `ApproveTest`, `StopBuyingPlanTest`, `MoveSuppliersPlanTest`. Close it only when all of them are covered.
  - The grant covers those two classes only. Report anything wider; do not edit it.
- **Not this story:** `DW-627` (a later story of its own), the shared test helpers of `DW-621`, the tests that combine this kind with "order short parts" (Story 26.3), and the generated dataset (Story 21.2).

## Technical Decisions

- **Why on-time should not move:** a move writes purchase orders and purchase order lines only. A shipment keeps its own supplier, and both the on-time cube and the engine's on-time share read the shipment's supplier. Story 25.3 measures this; it does not assume it.
- **How a move is written:** an order whose lines on order all move has its supplier changed. A moved line whose order also holds a line on order that stays goes to an existing order of the chosen supplier and keeps its own requested dates. "All" looks at lines on order only, so a changed order can also hold lines that were already shipped. That is the case the README sentence explains. Nothing is created or deleted.
- **Cause of `DW-597`:** the test base lists the record before its issue's analysis waits. If the product starts the analysis just before the press settles the record, the product closes the issue while the analysis is still running, and that analysis never finishes. A wait at clean-up does not help, because the issue already reads closed. A real press cannot meet this, because the reconciler lists a decision only when its analysis is ready.
- **One executor, one journal (AD-11):** only the executor applies a plan, through the documented data API, with references checked first, each before-state journaled and put-back in reverse order. There is no Undo. A tier 2 test applies a plan through the executor, and a test that needs a clean state starts from a restore.
- **Data homes (AD-13):** only the installer's load and the executor write the product's business data. Everything keys on the product's `uid`, never on a row ID or a creation time, so compare shipments and shipment lines by `uid`.
- **Test tiers (AD-22):** tier 1 needs no instance; tier 2 needs an instance but not the issue flow; tier 3 needs both. Tests that write run only on a throwaway stack from `ci/stack.sh`, never on a development slot. Tier 2 classes for this kind set steps `0 1 2a 3`.
- **Kind files only (AD-2, AD-4, AD-28):** nothing goes in `contract/`, `OcuDocket.Api` or `web/`, and no engine function is added. Figures in tests and in the README come from `expected/`, never typed again.
- **Product behavior:** confirm what a deployed (stub) product class does on a running instance before relying on it.

## UX & Interaction Patterns

- "Unreliable" appears in this decision and its setting only. The on-time tile never says it, and a move does not change the tile's figures.
- README text is plain and for a reader who does not know the code.

## Cross-Story Dependencies

- Story 25.3 builds on 25.2's plan, `MoveSuppliersPlanTest` and `docs/readme/39-move-suppliers.md`.
- The `DecisionPlanCase` change reaches every decision plan test on that base (shipping rule, stop buying and short today among them), so run them all.
- `DW-597` belongs to a group of test timing entries due before Story 30.5. The others in the group stay with their own owners.
- Epic 24 ("order short parts") shares the engine's supplier choice and is not merged yet. At the integrate-forward, each epic's step 3 test classes must quiet the other's decision.
