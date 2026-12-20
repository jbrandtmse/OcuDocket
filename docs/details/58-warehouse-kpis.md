## Warehouse KPIs

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Task 4 asks for the warehouse KPIs, each defined over a cube. This part covers the KPIs of the contest's tasks that task 4 checks: stock expiring within 3 weeks, expired stock, late sales orders, overdue shipments and revenue by basket. They are tiles under the decision list, and each tile has a "Definition" link that opens its three terms. They need step 1, and the answers below are for the supplied data on the default as-of date, Friday, December 11, 2026.

With the guide on, open "Warehouse dashboard" under "The four tasks" on the home view: task check 4 sets each KPI's figure below beside the figure now.

The IRIS BI dashboard "<!-- definition: step-1-engine calls.dashboard.name -->OcuDocket KPIs<!-- /definition -->" charts the counts and amounts behind these figures. "Dashboards" under "Other views", and the link under the rows of task check 4, open it in a new tab, signed in with the account you use, with no second sign-in.

### Stock expiring within 3 weeks

The share of stock expiring within 3 weeks reads <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.share -->52.6% of stock on hand. It is worked from two raw KPI values: <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.units -->64,569 units that expire within 21 days, out of <!-- expected: supplied/2026-12-11/step-1-engine/stock.on-hand.units -->122,783 units on hand.

- What is counted: <!-- definition: step-1-engine warehouse.expiring.counted -->Units on hand that are not expired and expire within 21 days, as a share of all units on hand.<!-- /definition -->
- Against which date: <!-- definition: step-1-engine warehouse.expiring.against -->The as-of date. A lot that expires on it is not expired, and one that expires 21 days after it is counted.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine warehouse.expiring.left-out -->Lots of quantity 0.<!-- /definition -->

Expired stock is not in this share. It is shown separately, on its own tile. Counting both, with the <!-- expected: supplied/2026-12-11/step-1-engine/stock.expired.units -->5,091 expired units, the share is <!-- expected: supplied/2026-12-11/step-1-engine/stock.expiring.21.share-with-expired -->56.7%.

### Expired stock

Expired stock reads <!-- expected: supplied/2026-12-11/step-1-engine/stock.expired.lots -->8 lots with <!-- expected: supplied/2026-12-11/step-1-engine/stock.expired.units -->5,091 units.

- What is counted: <!-- definition: step-1-engine warehouse.expired.counted -->Lots and units on hand whose expiry date is before the as-of date.<!-- /definition -->
- Against which date: <!-- definition: step-1-engine warehouse.expired.against -->The as-of date. A lot that expires on it is not expired.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine warehouse.expired.left-out -->Lots of quantity 0.<!-- /definition -->

### Late sales orders

Late sales orders reads <!-- expected: supplied/2026-12-11/step-1-engine/sales.late-orders -->94.

- What is counted: <!-- definition: step-1-engine warehouse.late.counted -->Sales orders that are open or part-shipped, have a line that no shipment of quantity above 0 ships, and have a requested ship date before the as-of date.<!-- /definition -->
- Against which date: <!-- definition: step-1-engine warehouse.late.against -->The as-of date. An order whose requested ship date is the as-of date is not late.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine warehouse.late.left-out -->Orders that are not open or part-shipped. A shipment line of quantity 0 ships nothing and counts nowhere.<!-- /definition -->

As of Friday, December 11, 2026, another reading of late sales orders, which also counts an order whose requested ship date is the as-of date, gives <!-- expected: supplied/2026-12-11/step-1-engine/sales.late-orders.on-or-before -->113.

### Overdue shipments

Overdue shipments reads <!-- expected: supplied/2026-12-11/step-1-engine/shipments.overdue.shipments -->18.

- What is counted: <!-- definition: step-1-engine warehouse.overdue.counted -->Supplier shipments with no delivery date that have been on the way, from their ship date to the as-of date, for at least as many days as the longest delivery on record.<!-- /definition -->
- Against which date: <!-- definition: step-1-engine warehouse.overdue.against -->The as-of date, which ends the count of days on the way.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine warehouse.overdue.left-out -->Shipments that have a delivery date. With no delivery on record, nothing is overdue.<!-- /definition -->

### Revenue by basket

Revenue by basket reads <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered -->$361,968.39 ordered.

- What is counted: <!-- definition: step-1-engine warehouse.revenue.counted -->The value of every sales order line, shipped or not, added up for each basket. The baskets and their figures:<!-- /definition -->

| Basket | Ordered |
| --- | --- |
| Classic Holiday Cookie Basket | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod001 -->$38,510.37 |
| Peppermint Lovers Basket | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod002 -->$31,491.00 |
| Chocolate Deluxe Basket | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod003 -->$53,091.15 |
| Gingerbread House Kit Basket | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod004 -->$38,781.38 |
| Nutcracker Nut Sampler | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod005 -->$43,991.20 |
| Fireside Snack Box | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod006 -->$26,091.30 |
| Winter Wonderland Grand Basket | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod007 -->$79,641.15 |
| Office Party Sharing Tray | <!-- expected: supplied/2026-12-11/step-1-engine/sales.revenue.ordered.prod008 -->$50,370.84 |

- Against which date: <!-- definition: step-1-engine warehouse.revenue.against -->No date. Every sales order line counts, whatever the as-of date.<!-- /definition -->
- What is left out: <!-- definition: step-1-engine warehouse.revenue.left-out -->Nothing. An order of any status counts, and so does a line that has not shipped.<!-- /definition -->
