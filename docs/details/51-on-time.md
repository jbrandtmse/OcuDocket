## Task 1: the supplier performance KPI

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Each supplier's on-time share comes from two raw KPIs of the product's KPI framework over OcuDocket's own cube, which brings in purchase orders and supplier shipments: its delivered shipments, and those delivered on time. OcuDocket works the share from the two counts, because the product's percentage KPI rounds its value up to a whole percent (reported as https://github.com/intersystems-community/sco-bug-reports/issues/23). With the guide on, open "Supplier performance KPI" under "The four tasks" on the home view: task check 1 sets each supplier's figures beside the ones below.

For the supplied dataset as of Friday, December 11, 2026:

| Supplier | Delivered | On time | On-time share |
| --- | --- | --- | --- |
| North Pole Confections | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0001.delivered -->304 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0001.on-time -->287 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0001.share -->94.4% |
| Golden Oven Bakery | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0002.delivered -->292 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0002.on-time -->186 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0002.share -->63.7% |
| Cocoa Ridge Chocolatiers | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0003.delivered -->276 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0003.on-time -->247 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0003.share -->89.5% |
| Harvest Hollow Nut Co. | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0004.delivered -->259 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0004.on-time -->240 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0004.share -->92.7% |
| Prairie Crunch Snacks | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0005.delivered -->267 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0005.on-time -->159 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0005.share -->59.6% |
| Ribbon & Box Packaging | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0006.delivered -->269 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0006.on-time -->262 | <!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0006.share -->97.4% |

- What is counted: <!-- definition: step-1-engine ontime.kpi.counted -->Each supplier's delivered shipments, and of those the ones delivered on time. The share is the on-time count divided by the delivered count.<!-- /definition -->
- Against which date: <!-- definition: step-1-engine ontime.kpi.against -->The requested delivery date of each shipment, by calendar date: delivered on or before it is on time. The quantity delivered is not checked, and the committed date and the estimated arrival are not used.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine ontime.kpi.left-out -->Shipments still on the way. Every delivery recorded counts, whatever its date: the as-of date does not change these counts.<!-- /definition -->
