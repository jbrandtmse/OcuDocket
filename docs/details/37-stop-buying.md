## Stop buying parts that are already covered

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Step 2a lists one decision about parts that are already covered: "<!-- definition: stop-buying stop-buying.decision.title -->Stop buying parts that are already covered<!-- /definition -->". A part is covered when its stock that can ship and the shipments already on the way meet its demand through the horizon, January 31, 2027, without counting what is on order. Purchase order lines for a covered part only add stock that may expire unused, so the decision shows how many of them can still be stopped.

### The rule

A purchase order line can still be stopped when it is on order for a covered part within the horizon, nothing on its purchase order has shipped, and the order's requested ship date is after the as-of date. A line that is canceled, or whose order's requested delivery date is after the horizon, is not on order, and an order with any shipment against it cannot be stopped. The deadline is the earliest requested ship date among the lines that can still be stopped, and the money at risk is their value.

### What it finds

As of Friday, December 11, 2026, <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.covered.parts -->10 parts are covered, and <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.lines -->212 purchase order lines for them are on order: <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.units -->57,611 units, worth <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.value -->$415,894.50. Of those lines, <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.lines -->172 (<!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.units -->48,640 units, worth <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.value -->$343,457.50) can still be stopped. The deadline is Sunday, December 13, 2026, and the money at risk is <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.value -->$343,457.50.

Under "See the lines" the decision lists each of those lines with its part, supplier, requested ship date, requested delivery date, units and value, and a total row first that the lines add up to.

### The options

- Cancel the lines (recommended) takes them off order, so that the value on order for covered parts falls from <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.value -->$415,894.50 to <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.after.value -->$72,437.00.
- Defer the lines until after the horizon (cautious) moves them past January 31, 2027, with the same effect on the value on order within the horizon.
- Keep everything on order (leave as is) changes nothing.

Cancel and defer carry the value of the lines, so each asks first. The decision states three assumptions beside the figures they affect: the cover rests on the demand forecast, received goods carry no expiry date in the data, and nothing in the data says an order can be canceled or deferred, or at what cost.

### The Monday date

As of Monday, December 14, 2026, <!-- expected: supplied/2026-12-14/stop-buying/stop-buying.stoppable.lines -->166 lines (<!-- expected: supplied/2026-12-14/stop-buying/stop-buying.stoppable.units -->46,640 units, worth <!-- expected: supplied/2026-12-14/stop-buying/stop-buying.stoppable.value -->$329,175.00) can still be stopped, which leaves <!-- expected: supplied/2026-12-14/stop-buying/stop-buying.after.value -->$86,719.50 on order for covered parts. The deadline is Tuesday, December 15, 2026.
