## Shippable stock

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Shippable stock is the eighth KPI tile, under the other seven. It counts the units that can still ship under the current minimum days, and it needs step 2a. The answers below are for the supplied data on the default as-of date, Friday, December 11, 2026, with the minimum days at 21. The tile has a muted line that names the current minimum days, and a "Definition" link that opens its three terms.

Shippable stock reads <!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.21.units -->53,123 units. It is a count of units, never a percentage. Its cube, OcuDocketShippableStock, holds those units in <!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.21.lots -->57 lots; the tile shows the units only.

- What is counted: <!-- definition: step-1-engine shippable.kpi.counted -->Units on hand in lots that are not expired and can ship under the current minimum days.<!-- /definition -->
- Against which date: <!-- definition: step-1-engine shippable.kpi.against -->The as-of date.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine shippable.kpi.left-out -->Expired lots, lots that expire within the minimum days, and lots of quantity 0.<!-- /definition -->

With the minimum days at 14, the same stock reads <!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.14.units -->70,248 units.
