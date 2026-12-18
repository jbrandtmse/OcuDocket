# Epic 26 Context: The "chase overdue shipments" job

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 26 adds the build step 3 job `chase-overdue-shipments`. Sam sees every overdue shipment, with the ones carrying short parts first, and one Confirm marks them all as chased, with the time. Every shipment on the way shows its estimated arrival. Stories 26.0 to 26.3 are done: the Epic 25 leftover (move suppliers gives the same answer in either approval order) is settled, the job and its Confirm are built, and step 3 is proven as a whole (overdue cell reworded, the five-decision list, strip, guide order, Sam's Monday journey in the browser and the reset). One story is left. Story 26.4 tests the step 3 decisions after each other's approvals, so the behaviors the owner settled hold whatever order Sam works the list in.

## Stories

- Story 26.0: Epic 25 deferred cleanup (done)
- Story 26.1: List the overdue shipments as a job (done)
- Story 26.2: Confirm the chase: mark every listed shipment as chased (done)
- Story 26.3: Test the full five-decision list and the Monday journey (done)
- Story 26.4: Test the step 3 decisions across each other's approvals

## Requirements & Constraints

- **Overdue rule (engine-owned, never re-implemented):** a shipment is overdue when it has been on the way at least as long as the longest delivery on record (7 days in the supplied dataset). The cell reads "At least as long as the longest delivery on record" (reworded in 26.3; the older "longer than any delivery on record" wording is retired). Short today chases exactly the shipments this rule marks: one (440 candy canes) on December 11, four on December 14.
- **Job behavior (built):** lists overdue, unchased shipments with supplier, parts, units, value and days on the way, short-part rows first (18 shipments, $50,882.50 on December 11; 41, $117,745 on December 14). Confirm marks every listed shipment chased; a chased shipment leaves the list; the job leaves the strip when none is left. No amount, so Confirm never opens the large-amount step.
- **Full plan (proven in 26.3):** with steps `0`, `1`, `2a` and `3` on, exactly five decisions: Today holds short today; This week holds stop buying, order short parts, move suppliers, shipping rule. The test derives that order from the five kinds' `expected/` files by the list's grouping and ordering rule, never from the engine's own `decision-order` answers.
- **Cross-approval behaviors 26.4 pins (owner answers U-197, U-208, U-210, U-217):**
  - Order short parts and move suppliers, approved in either order with the created rows applied, end with the same lines moved, the same value left with unreliable suppliers, and no part the lateness check finds newly short.
  - In the full-order-first state, the move-suppliers reason served through the real `OcuDocket.Flow.Shape` on a stack names the newly short part, its units and day from the engine (DW-655).
  - After the full order is approved, every other decision keeps its figures on December 11 and December 14.
  - Short today approved as of December 14 marks exactly the four overdue shipments.
  - Between December 18 and 31, "Order nothing" approved in the late shape (recommended, cautious and leave-as-is as the item labels it, including the gone-decision path) orders nothing and settles as Order nothing.
- **26.4 test hygiene:** the step 3 tier 2 list tests (short today, order short parts, move suppliers, chase overdue shipments) extend one shared base for the helpers they repeat (Pass, Waits, AwaitTask, Figures, StateOf, IssueOf, Records); none copies them (DW-621). The README's and `OrderShortPartsListTest`'s "short by" figures are read from `supply.partNNN.short` in `step-2a-engine.json`. One executor test has the product itself refuse a well-formed value partway and checks the rows written before it are put back.
- **Race measurement (26.4):** run `OcuDocket.Test.Tier3.Flow.ReraiseRace.Run` once on the shipped Story 32.1 re-raise code on a throwaway stack; record closes met, re-raised and `failed_product` beside the implement-stage figures.
- **Figures:** read from `expected/` for both dates, never typed. If a fresh-install figure moves, or a tested state still finds a newly short part after the recommended move, stop and take it to the Planner.

## Technical Decisions

- **Jobs (AD-19):** the job's issue is raised by the product's KPI with an analysis and no workflow task; Confirm is a command to the change item, applies to the whole list, never uses `completeissueworkflow`; afterward the state is confirmed.
- **Candidates (AD-27):** uid is kind and subject joined by `__` (`chase-overdue-shipments__all`). States: open, settled, confirmed, withdrawn, failed; a settled or withdrawn item does not return before a restore.
- **Executor (AD-11):** the only writer of business data, `OcuSetting` and `ocuChasedTime`; journals before-states, puts back in reverse order on failure and logs the action failed. `@now` is replaced by the log entry's time; short today's chase mark holds the instant of its decision log entry.
- **Server writes every sentence (AD-15):** the rules core returns catalog keys and typed values; money is a two-place decimal string. Pin word for word only wording marked Fixed; otherwise tests name a state or read the text from the catalog.
- **Expected answers (AD-21):** `expected/` is the only place an expected figure is stated, for the snapshot date and the Monday date.
- **Test tiers:** tier 1 rules with `unittest`, no instance; tier 2 executor and API on an instance; tier 3 one Approve or Confirm per kind with the issue flow; browser tests in Playwright, Chromium. Use only throwaway stacks.
- **Owned and held files:** the catalog, `contract/`, `items.py` and `OcuDocket.Flow.Shape` have owners; edit them only under the owner's rules or an explicit grant. Files held by other epics (Epics 33 and 34, for example `ci/install-tier/log.sh`) are not edited; 26.4 makes no further edit to `log.sh`.

## Cross-Story Dependencies

- Story 26.4 runs on a head holding Epics 22 to 25 and 32 and Stories 26.0 to 26.3; it pins the move-suppliers behavior Story 26.0 settled.
- Within 26.4, the shared tier 2 test base (DW-621) comes before the order short parts and move suppliers cross-order tests.
- Epic 22 owns the engine functions and the `ocuChasedTime` declaration; Epic 2 the overdue rule; Epic 32 the re-raise code `ReraiseRace` measures.
