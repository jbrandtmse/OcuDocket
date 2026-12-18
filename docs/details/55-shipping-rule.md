## The shipping rule decision

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Step 2a lists one decision about the shipping rule: "<!-- definition: shipping-rule shipping-rule.decision.title -->Keep or relax the 3-week shipping rule<!-- /definition -->". The contest states the rule as given: a lot ships only if it expires more than 21 days after the as-of date. The decision shows the stock that rule holds back and what a lower minimum days would save.

### What the rule holds back

As of Friday, December 11, 2026, with the minimum days at 21, <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.lots -->54 lots holding <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.units -->64,569 units are not expired but expire within 21 days, so they cannot ship. That is <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.share -->52.6% of the <!-- expected: supplied/2026-12-11/step-1-engine/stock.on-hand.units -->122,783 units on hand. Expired stock is not in this figure, and the decision shows it separately. Counting the <!-- expected: supplied/2026-12-11/step-1-engine/stock.expired.units -->5,091 expired units too, the share is <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.share-with-expired -->56.7%.

As of Monday, December 14, 2026, <!-- expected: supplied/2026-12-14/step-1-engine/stock.expiring.21.lots -->55 lots holding <!-- expected: supplied/2026-12-14/step-1-engine/stock.expiring.21.units -->65,426 units cannot ship, which is <!-- expected: supplied/2026-12-14/step-1-engine/stock.expiring.21.share -->53.3% of the stock on hand.

Under "See the lots" the decision lists each of those lots with its part, units, value and expiry date, and a total row first that the lots add up to. The deadline is the first day after the as-of date on which a lot that can ship that day no longer can: Saturday, December 12, 2026 as of December 11, and Tuesday, December 15, 2026 as of December 14.

### What each minimum days saves

What each lower minimum days saves is worked out from the demand over the horizon: the demand forecast and the open sales orders. A lower minimum days saves stock that would otherwise expire unused, and it leaves stores the shelf life the table gives: the minimum days less the longest delivery to a store on record, which is <!-- expected: supplied/2026-12-11/step-2a-engine/supply.store-delivery.longest-days -->4 days. The figures are for December 11, 2026.

| Choice | Saves | Shelf life left for stores |
| --- | --- | --- |
| Keep the 3-week rule (recommended) | nothing | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.shelf-life-left.21 -->17 days |
| Relax to 14 days | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.saves.14.units -->5,906 units, <!-- expected: supplied/2026-12-11/step-2a-engine/supply.saves.14.value -->$31,661.00 | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.shelf-life-left.14 -->10 days |
| Relax to 7 days | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.saves.7.units -->11,689 units, <!-- expected: supplied/2026-12-11/step-2a-engine/supply.saves.7.value -->$61,855.00 | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.shelf-life-left.7 -->3 days |
| Pack until expiry (0 days) | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.saves.0.units -->18,129 units, <!-- expected: supplied/2026-12-11/step-2a-engine/supply.saves.0.value -->$96,135.00 | <!-- expected: supplied/2026-12-11/step-2a-engine/supply.shelf-life-left.0 -->0 days, shown as none |

The money at risk of the decision is what packing until expiry saves. No minimum days saves the rest of the stock that expires unused: <!-- expected: supplied/2026-12-11/step-2a-engine/supply.expires-unused.0.value -->$477,062.00 as of December 11.

The savings and the money at risk are rounded to the nearest dollar, and this table quotes them as the screen shows them.

As of Monday, December 14, 2026, relaxing to 14 days saves <!-- expected: supplied/2026-12-14/step-2a-engine/supply.saves.14.units -->5,776 units and <!-- expected: supplied/2026-12-14/step-2a-engine/supply.saves.14.value -->$31,636.00.

The savings rest on the demand forecast.

### What approving does

Approving a lower minimum days changes the minimum days setting, and the shippable stock follows it. The same command reloads the settings before it works the figures again. As of Friday, December 11, 2026, relaxing to 14 days takes the shippable stock from <!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.21.units -->53,123 to <!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.14.units -->70,248 units. Keeping the 3-week rule changes nothing: the answer reads "You kept the 3-week rule. Nothing was changed." and the decision is recorded.

Once a decision is settled, whichever option was chosen, it does not come back before a reset, even if the minimum days is later set back to 21. There is no Undo. Settings is the way back from a relaxed rule.
