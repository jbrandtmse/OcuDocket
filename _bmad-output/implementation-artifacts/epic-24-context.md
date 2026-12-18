# Epic 24 Context: The "order short parts" decision

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 24 adds the second build step 3 decision kind, `order-short-parts`. It is one decision that covers every part that will run short against need through the horizon. Sam can order the full shortfall, order only what is needed through the end of the current month (the cautious option), or order nothing (leave as is). Each choice shows its cost, and a week table shows supply against need week by week. Approving an order creates one purchase order per part, delivered the day before the short day that the order-by date is worked from. After the cautious option, the result states the shortfall that remains. On the supplied dataset the decision sits under "This week" with $145,311.08 at risk. Stories 24.1 (the kind raised and served) and 24.2 (the plan, the purchase orders, the results, the executor's read-back) are done. Story 24.3 is the burn-down for the owner's conditions on veto answers U-201 and U-203: the catalog's names must be the dataset's own, the executor must refuse a malformed decimal before calling the product, and the handoff must record the platform fact 24.2 measured.

## Stories

- Story 24.1: Raise "order short parts" with its options, facts and week-by-week table (done)
- Story 24.2: Approve an order: create the purchase orders, or state the shortfall left (done)
- Story 24.3: Epic 24 burn-down

## Requirements & Constraints

- **Detection:** one candidate, uid `order-short-parts__all`, while one or more orderable short parts exist, and none otherwise. The deadline is the earliest order-by date. Money at risk is the forecast revenue not built if nothing is ordered (the basket rule).
- **Supplied dataset, as of December 11:**
  - Dark Chocolate Santas (PART008): order-by date December 14, worked from December 22, delivery December 21. 10,570 short. Unit cost $3.25.
  - Gingerbread Cookies (PART004): order-by date December 27, worked from January 4, delivery January 3. 4,660 short. Unit cost $4.50.
  - Supplier SUP-0006, Ribbon & Box Packaging, on time for 262 of 269 (97.4%), with the note that every supplier supplies every part at the same price.
  - Money at risk **$145,311.08** (U-200): 2,642.5 trays × $54.99, shown as 2,643 Office Party Sharing Trays not built.
- **Options:**
  - Full order: $55,322.50 ($34,352.50 Santas, $20,970.00 Gingerbread). It is recommended, and its effect line reads "Forecast revenue not built" $145,311.08 → $0.00.
  - Cautious: through December 31, 2,014 Santas for $6,545.50, no Gingerbread. Its effect is $145,311.08 → $117,623.61, and the remaining shortfall is 13,216 units.
  - Order nothing: no plan and no data change. The decision is settled and its log entry kept.
- **As of December 14 (tier 1):** order-by dates are December 18 and December 29. The full order is 9,524 + 4,261 for $50,127.50, within one dollar of the stated $50,128.47. The cautious option is 968 Santas, leaving 12,817 units and $117,627.54. The 2/7-unit remainder after the full order does not count as a short day.
- **Result texts:**
  - The cautious result (AC 3 amended, veto U-202) reads "Done. You ordered what is needed through {date}. The remaining shortfall is {amount}. {figure}: {before} → {after}. {n} decisions left." The amount is in units. The remaining-shortfall sentence comes before the effect line, which the shared notice renders.
  - No new decision is raised before a reset, although parts are still short (FR-12, AD-27).
  - The full order asks first with "Agree to order $55,322.50".
- **Rules settled in 24.2 (keep them):**
  - DW-611: the full quantity is the peak carried shortfall from the delivery day through the horizon, rounded half up. The cautious quantity is the peak through the month end. A part whose full quantity rounds to 0 is not ordered and sets no deadline.
  - "No short day" is judged in whole units.
  - DW-610 / E13 F-3: a short part with no one unit price is not ordered and adds nothing to cost or money at risk. If it has an order-by date, it is named in `fact.no-price`.
  - DW-517: a created line's value is units × price, and the plan refuses a value that is not a whole number of cents.
- **Story 24.3 conditions (owner answers U-201, U-203):**
  - **DW-617:** every supplier, part and basket name in `OcuDocket.Text.OrderShortParts` is the dataset's own name, title-cased only and never reworded. A tier 1 test pins it against the supplied dataset, and the kind's new texts pass the public-text review (plain US English, Sam's voice).
  - **DW-618:** a plan value for a property the product declares numeric that is a string but not a decimal number is refused before any call to the product. Nothing is sent, every earlier write of the plan is put back, and the action is logged failed. This needs a test and a demonstrated mutation. A decimal string is still sent as a number, and a non-numeric property keeps its string.
  - **DW-619:** add an entry to the handoff's platform facts beside the existing ones. It records that the data API answers `internal` to a decimal string for a purchase order's `orderValue` and a line's `value`, and takes a JSON number (measured in 24.2). It is evidence only, and nothing is filed.
- Never change an AC figure or the data to fit a measurement. Every stated figure in a test is read from `expected/`.

## Technical Decisions

- **Kind files (AD-2, AD-28):**
  - `python/ocudocket/kinds/order_short_parts.py` provides `detect`, `figures` and `plan`.
  - The catalog `OcuDocket.Text.OrderShortParts`, which holds own-kind name keys `<supplier>.name`, part and basket keys with fallbacks.
  - `OcuDocket.Ops.OrderShortPartsKpi`.
  - `expected/supplied/<2026-12-11|2026-12-14>/order-short-parts.json`. Add keys only, never a new file.
  - Nothing goes in `contract/`, `OcuDocket.Api` or `web/`. No engine function is added (AD-4).
- **Pure rules core (AD-1):** no `iris` import and no clock, file, network or environment read. Money is a `Decimal` and a two-place string at every boundary, never a float (`items.check_plan` refuses one). Text is returned as keys and numbers only (AD-15, U-194).
- **Plan (AD-11):**
  - `plan` re-works from the tables through the same `_worked` that `detect` uses. If the decision is gone, it raises a ValueError naming the decision. `order-nothing` returns the empty plan first.
  - For each ordered part, in part-uid order, it creates a `PurchaseOrder` (`supplierId`, `orderStatus` "Open", `orderPlacedDate` as-of `T00:00:00Z`, `requestedDeliveryDate`, `orderValue`) and then its `PurchaseOrderLine` (`purchaseOrderId`, `lineNumber` "10", `productId`, `quantity`, `value`, `status` "Active").
  - Created uids are `items.created_uid(candidate uid, place)`, for example `order-short-parts__all__1`.
- **Executor (`src/OcuDocket/Flow/Executor.cls`), the 24.3 surface:**
  - `CheckRow` checks that the supplier, the part and the order exist before any call.
  - `WriteRow` journals the before-state and calls the product. After a create, it reads the row back (DW-427). Through `Dropped`, a sent non-empty field that is served absent, null or "" fails that row, and so does a row that cannot be read back. The run then puts back in reverse order.
  - `Resolved` with `IsNumber` (veto U-203, kept) sends a decimal string as a JSON number when the compiled `SC.Data.<object>` property is numeric, for every set and create of every kind. A digit-holding string property such as `lineNumber` keeps its text.
  - DW-618 adds the refusal of a non-decimal string for a numeric property. The refusal sits on that path, before `Call`.
- **Tests:**
  - `ExecutorTest` and `ExecutorFixture` already pin the read-back and the number conversion. Use the fixture switches `drop`, `dropAs`, `readFail`, `recordSent`, `commit`, `fail`.
  - The tier 2 class `OrderShortPartsPlanTest` (steps `0 1 2a 3`, `Installer.RunDeclarations()`) plants the probe `ocudocket_io/zz_order_probe.py` and restarts the change item after planting and after removing it.
  - The tier 1 tests are `python/tests/test_order_short_parts.py` and `test_order_short_parts_catalog.py`. The catalog test pins the exact key set.
- **Verification habits:** write only on a throwaway stack from `ci/stack.sh` (never slot A). Run one tier 2 class per call, and check that no analysis is left open before or after. Each AC gets a Rule 19 `mutation:` line, applied, seen red and reverted.
- **Open follow-ups (deferred in 24.2):**
  - DW-614: the peak quantity can exceed the horizon figures. This is theoretical on the supplied data.
  - DW-615: tier 3 helpers repeated across scripts. This is escalated to the burn-down.
  - DW-616: plan-test helpers copied. Reopen if a fourth `DecisionPlanCase` subclass copies them.
  - Epic 23 retro F-1/A-1 is still open for whichever story next edits `Flow/Approve.cls`.

## UX & Interaction Patterns

- The title is "Order the parts that will run short". The recommended short form is "Order the full shortfall: $55,322.50".
- The supplier's note sits beside the supplier's name. The December 14 short day (212 Santas, too soon) is a fact apart from the options, with no deadline or urgency. It is still shown after the full order.
- Two figure-links: "See the baskets not built" and "See supply against need by week" (8 weeks on December 11).
- The large-amount step names the option and its amount. "Go back" and Escape change and log nothing, and the step never says "Confirm", "OK" or "Cancel".
- Names Sam reads (parts, baskets, suppliers) are the dataset's own, title-cased only (U-201).

## Cross-Story Dependencies

- Story 24.3 builds on 24.2's executor change (`Resolved`/`IsNumber`, `ExecutorTest`, `ExecutorFixture`) and 24.1's catalog and its exact-key test.
- Its handoff entry goes in `docs/handoff/ocudocket-bmad-handoff.md`, section 6 "Platform facts".
- A change to the executor touches every kind that applies a plan. Re-run `ExecutorTest`, the `*PlanTest` classes, and the tier 3 scripts that approve (`order-short-parts`, `short-today`, `stop-buying`, `approve`, `confirm`, `settled-reset`).
- Earlier epics this one rests on:
  - Epic 22's step 3 engine and `expected/.../step-3-engine.json`.
  - Step 2a's supply, need and `WeekTable`.
  - Epic 10's executor, journal and log.
  - Epic 23's leave-as-is Approve path and the step 3 tier 3 pattern.
- `FigureGateTest.cls` (held by Epic 27) lists `order-short-parts.json`.
- Later epics:
  - Epic 26's five-decision check expects order short parts under "This week" at $145,311.08.
  - Its UJ-1 reset test expects these purchase orders gone after `reset.sh`.
  - Its chase job names the Santas' and Gingerbread Cookies' overdue shipments.
