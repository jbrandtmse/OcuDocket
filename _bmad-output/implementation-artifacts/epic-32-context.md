# Epic 32 Context: Release readiness: settle the decisions before the tests pin them

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Settle, in the product, the open decision behaviors the owner has already ruled on, before Story 26.3 (the full five-decision list and Monday journey test) and Story 21.2 (the second dataset's reviewed expected answers) pin them in tests. After this epic, an open decision is never lost when the product closes its only open issue, the step 3 decisions offer only choices that do something and name every part the same way, short today chases exactly the shipments the engine calls overdue, every kind's leave-as-is option follows one path, and a Confirm result is announced where a screen reader hears it. The epic finishes before Story 30.5 (the release). Only Story 32.5 remains.

## Stories

- Story 32.1: Raise a decision again when the product closes its only open issue (done)
- Story 32.2: Leave out an order-short-parts cautious option that would order nothing (done)
- Story 32.3: Name each part by its dataset name in short today (done)
- Story 32.4: Chase the shipments the engine's overdue rule marks (done)
- Story 32.5: Give every kind's leave-as-is option one path (remaining)
- Story 32.6: Announce a Confirm result through the strip's existing live region (done)

## Requirements & Constraints

- **Fresh-install figures are frozen.** Every story keeps the fresh-install figures for December 11 and December 14 byte-identical unless its own acceptance criteria say otherwise. A figure that moves goes to the Planner and is not accepted locally.
- **Settled stays settled.** A settled decision stays settled until a reset, whichever option was approved, leave-as-is included. A decision Sam settled or the engine withdrew is never brought back.
- **Leave-as-is, one path (DW-607, Story 32.5).** Every kind's leave-as-is option takes the same path as any option, through the plug-in in `Recheck`, and accepts Decided 10 for every kind: a leave-as-is whose decision the plug-in no longer returns, or whose plan cannot be worked, fails like any option (outcome failed, changed 1, no executor call, the candidate failed with cause `action`, one failed log entry with no record, the press failed). The old "Nothing was changed." settle for a gone decision is not restored. A leave-as-is changes no stock, has no amount (none is checked) and never asks first; it may still record and mark, as short today's oldest-first records its pack list and chases the shipments the shared overdue rule marks.
- **Leave-as-is options by kind** (the served label `leave-as-is` marks them): stop buying `keep`; shipping rule `keep-21` (also recommended and cautious); short today `oldest-first`; move suppliers `keep` ("Leave as is", product number 3, can itself be recommended); order short parts `order-nothing`, which since 32.2 also carries the cautious label whenever the cautious order is not offered, and can be recommended. A leave-as-is whose plan has neither operations nor a record makes no data call and its effect is the nothing-changed words; any other is applied through the executor.
- **Wording for 32.5.** U-195's wording (the leave-as-is glossary entry in the PRD and the "Done, leave as is" row in the UX spec) is amended to say Decided 10 holds for every kind, each with an `[AMENDED <date>, Story 32.5, <ruling>]` marker; mockups are untouched. New public text is plain US English in Sam's voice and passes the public-text review.
- **Settled by done stories, keep intact.** 32.1: when the product closes an open decision's issue as `noLongerValid` with no press naming it, the reconciler ends the analysis the close left waiting and raises the same issue again, at most 3 times, with an event-log warning each time; the next such close fails it with cause `product` (shown through the existing failed-decision words). 32.2: order short parts offers its cautious option only when it orders something and less than the full order. 32.3: short today and order short parts name a part by its exact dataset name, units included, e.g. "Candy Canes (12 ct)". 32.4: short today's rows and chase both use the engine's overdue rule. 32.6: an orphan Confirm result is announced through the strip's existing live region without taking focus.

## Technical Decisions

- **One reconciler (AD-7 as amended by 32.1).** The reconciler is the only caller of `kpiissues`, `runissueanalysis` and `closeissue`, the only writer of an issue's status through the data API (for the re-raise), and the only builder of the candidate cubes. Never raise the pool size of the product item "Run Issue Analysis" above 1. Writes and the issue flow use only the product's documented REST calls.
- **Approve flow.** `OcuDocket.Flow.Approve` asks the plug-in (`ocudocket_io.recompute:plan`) for the plan of every option in `Recheck`, leave-as-is included, since Story 23.2 removed the early return; `IsLeaveAsIs` reads the label. Decided 10 is pinned today only by `ShortTodayPlanTest` (h), so 32.5 is chiefly the proof for the other kinds plus the wording; a code change in `Approve.cls` is needed only if a kind's leave-as-is does not already follow this path.
- **Tier 2 test base.** `StopBuyingPlanTest` and `ShippingRulePlanTest` extend `OcuDocket.Test.Flow.DecisionPlanCase` and build a test-only `Approve` subclass from their `CommandSource` XData. 32.5 adds a gone-decision case to each, in the pattern of `ShortTodayPlanTest` (h): its `CommandSource` overrides `Recheck` to ask for a subject the plug-in does not return while `^OcuDocket.Test("gone")` is set, and the test kills the switch right after the Approve. The base lists a record only once its issue's analysis is ready, and its teardown (`EndRaised`) fails a test on DW-632's signature, so a gone-decision case must leave no analysis uncompleted. A longer settle or a retry is not a fix. These tests are STACK ONLY, never a development slot.
- **DW-634.** When 32.5 edits `StopBuyingPlanTest` (or `ShortTodayPlanTest`), correct its stale `CommandSource` comment, which says a test record has no product issue, as `MoveSuppliersPlanTest` words it.
- **Catalog-only strings, one decision shape.** No string outside the catalogs under `OcuDocket.Text`; a kind story adds nothing to `contract/`, `OcuDocket.Api` or `web/`. A quantity is one function in `ocudocket/engine/`.
- **Tests by tier.** Tier 1 covers the rules core against the dataset, tier 2 applies plans through the executor, tier 3 runs against a live stack through `completeissueworkflow`.

## UX & Interaction Patterns

- A leave-as-is result still leads with "Recorded."; the next sentences say what it recorded and marked, or that nothing was changed. A gone leave-as-is shows the same failed result as any option.

## Cross-Story Dependencies

- Stories 26.3 and 21.2 wait on this epic (26.3 also on Story 26.0, which settles DW-627 in the move suppliers recommendation), and the epic finishes before Story 30.5.
- 32.5 touches Story 23.2's leave-as-is behavior (its chase is now the shared overdue rule's set, 32.4), Epic 25's move suppliers `keep` and 32.2's order-nothing labels; the Epic 23 retro item A-1 (sprint status) is settled by it.
- What is left of DW-597, plus DW-599 and DW-600 (tier 2's unfinished-analysis and reconcile flakes), belongs to Story 33.2.
