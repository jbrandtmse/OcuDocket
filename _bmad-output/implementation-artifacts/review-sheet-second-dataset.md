# Review sheet: expected figures of the generated data

Check every figure with one command. It works each figure again with the rules core over `data/second` (Python only, no instance), prints it with that value beside the value in the expected file and a mark, and exits with 0 only when all of them match:

    cd python && python3.12 -B -m tests.second_expected compare

The files are `expected/second/2026-12-11/` (10 files, 198 figures), written by `cd python && python3.12 -B -m tests.second_expected files` from the rules core over `data/second` (seed 1) at the default settings. This sheet is built from those files by `... second_expected sheet`; regenerate it with that command and never edit it. It holds no review record: the lead records the owner's answer in the story spec.

Below, each of the 13 rule groups says in one line what the rule computes and how many of the figures it makes, then shows 2 or 3 spot figures. For each spot you get where you see the same number after installing with `OCUDOCKET_DATASET=second` (the screen place and the REST call with its field), and the rows of `data/second/` that produce it, so that you can check it by hand from the CSV files. A figure marked install output only has no screen: it is the line the install prints for it. A key list that is cut shows its first keys and counts the rest.

The figures are worked for the as-of date 2026-12-11, the horizon 2027-01-31 and the default minimum days 21. For a figure of a simulation (the need, supply and short-part groups) the listed rows are the inputs of a week-by-week simulation that the rules core works: they are what it reads, not numbers you add up by hand, so use the compare command for those.

## 1. Expired and expiring stock

Rule: A lot is expired when its expiry date is before the as-of date; it is expiring when it is not expired and expires within the window (step 1 engine: stock.expired_stock, stock.expiring_within). The share figures are those units over the units on hand; the share-with-expired figures add the expired units to them first.

Figures in the group: 23.

- `step-1-engine/stock.expired.units` = 999
  - You see it: KPI tile "Expired stock" (its units and lots). REST: GET /v1/kpis, the item named "Expired stock", field figure.text.
  - Rows of `data/second/productInventory.csv` (column `id`, 11 in all): the lots of quantity above 0 whose ExpirationDate is before the as-of date. Keys: `5ec8e9d7-a018-148a-40d5-10fd880e180b`, `81ee476c-0ee2-4bf5-8010-7138afef1ac1`, `7c68d11c-0462-b19a-88fa-e168a01d9d30`, `f3fdfbe3-cb63-74a2-330b-abd53f941ef5`, `d847a872-2ad5-b896-ac17-4911eda92bb4`, `212d7797-0820-e869-16f6-6dbd7d0b6da5`, `823647d0-b856-aece-8501-bcaa9bdcc7f7`, `f9d36e2e-2676-a183-ade8-9793ed004c2c`, `bdf6c6c8-9ce5-c1e9-07a8-ad235310fbc7`, `43c1ef62-bed7-760b-1bc1-537d82e66b1d`, `57a92bdf-0930-6f65-a1d6-f5f2e3c043a9`.
- `step-1-engine/stock.expiring.21.units` = 2177
  - You see it: KPI tile "Stock expiring within 3 weeks", its counts line ("... of ... units."). REST: GET /v1/kpis, the item named "Stock expiring within 3 weeks", field setting.
  - Rows of `data/second/productInventory.csv` (column `id`, 10 in all): the lots of quantity above 0 not yet expired whose ExpirationDate is on or before the as-of date plus 21 days. Keys: `a9921b68-88c0-2502-80cf-4d5118b8a008`, `0e5c9beb-18f2-fbfe-80fb-7da0c8b0da28`, `a45f419c-3d76-9af5-a190-90a48d2707d7`, `475c61b1-f59c-1868-6dae-3f6163c47f8a`, `57508c39-c230-0bd7-3e49-b1ad54700723`, `c700c80c-0aac-9fbf-eecf-55596a6213e1`, `9d13b2fb-890a-134e-55e6-775b80bbe14e`, `098bbbbf-a186-d5c2-53df-5e656cb13cd1`, `b8b72aa9-eaaa-6481-1c4f-ab7b74c472bb`, `354fc5f4-53c2-f8af-b9cb-193c2f172edb`.

## 2. Stock on hand, shippable stock and the shipping rule

Rule: A lot can ship only if it expires after the as-of date plus the minimum days (stock.can_ship). The shipping rule's deadline is the earliest shippable expiry less the minimum days. The expires-unused, saves and shelf-life figures are the step 2a supply simulation at each minimum days; the store-delivery figure is the longest warehouse-to-store delivery on record.

Figures in the group: 35.

- `step-1-engine/stock.on-hand.units` = 55107
  - You see it: KPI tile "Stock expiring within 3 weeks", the total of its counts line ("... of ... units."). REST: GET /v1/kpis, the item named "Stock expiring within 3 weeks", field setting.
  - Rows of `data/second/productInventory.csv` (column `id`, 87 in all): every lot of quantity above 0. Keys: `61263fdd-428c-28b6-ecff-122903b27030`, `1e10553b-2e9c-6156-0e24-c78772904d18`, `972ab68b-b300-db60-1f21-b4dae7b128fd`, and 84 more.
- `step-1-engine/stock.shippable.21.units` = 51931
  - You see it: KPI tile "Shippable stock" at the default minimum days. REST: GET /v1/kpis, the item named "Shippable stock", field figure.text.
  - Rows of `data/second/productInventory.csv` (column `id`, 66 in all): the lots of quantity above 0 whose ExpirationDate is after the as-of date plus 21 days. Keys: `61263fdd-428c-28b6-ecff-122903b27030`, `1e10553b-2e9c-6156-0e24-c78772904d18`, `972ab68b-b300-db60-1f21-b4dae7b128fd`, and 63 more.
- `shipping-rule/shipping-rule.deadline` = "2026-12-13"
  - You see it: Decision list row "Keep or relax the 3-week shipping rule". REST: GET /v1/decisions, groups[].decisions[] of that title, field deadline.
  - Rows of `data/second/productInventory.csv` (column `id`, 2 in all): the lot or lots that can still ship at the minimum days and expire first: the deadline is their ExpirationDate less the minimum days. Keys: `7925de5f-ce7b-351f-bf38-0f9294b0cd98`, `13c4be39-cbdc-ee0d-3cf9-c6230c607fe9`.

## 3. Supplier deliveries

Rule: On-time share is the shipments delivered on or before the requested delivery date over those delivered, for each supplier (deliveries.on_time_share); the longest delivery is the most days from ship date to delivery date (deliveries.longest_delivery_days). A shipment is on the way while it has no delivery date, and overdue once it has been on the way at least as long as the longest delivery (deliveries.on_the_way, deliveries.overdue_shipments); those figures count their shipments, units and value.

Figures in the group: 25.

- `step-1-engine/on-time.sup-0001.share` = "55.7"
  - You see it: Task check 1, "Supplier performance KPI": the supplier's row. REST: GET /v1/kpis/task-checks, task 1, rows[] of that supplier, field now.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 88 in all): the delivered shipments of SUP-0001 (DeliveryDate recorded); on time is a DeliveryDate on or before RequestedDeliveryDate. Keys: `5829abea-b569-de7d-7b4e-2ad68533a4b3`, `c49a2ba1-4ec4-fe7f-df82-bbacd9e3f8a9`, `b84dc0df-bf15-b442-4ffd-66e67515c79e`, and 85 more.
- `step-1-engine/delivery.longest-days` = 12
  - You see it: Install output only: its CHECK line.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 1 in all): the delivered supplier shipments with the most days from ShipDate to DeliveryDate. Keys: `898849e3-ac20-4da3-d322-2cf29c012483`.

## 4. Sales orders

Rule: A sales order is late when it is open, has a line no shipment ships and has a requested ship date before the as-of date (sales.late_sales_orders); the on-or-before figure counts a requested ship date on the as-of date as late too; a basket's revenue is the value of every line of that product (sales.ordered_revenue_by_basket).

Figures in the group: 11.

- `step-1-engine/sales.late-orders` = 52
  - You see it: KPI tile "Late sales orders". REST: GET /v1/kpis, the item named "Late sales orders", field figure.value.
  - Rows of `data/second/salesOrders.csv` (column `ID`, 52 in all): the open or part-shipped orders that have a line no shipment line ships and a RequestShipDate before the as-of date. Keys: `7e4d42a8-4a7b-d3cc-0801-47e0bc3b4858`, `d9e46a16-e110-1f9c-15a5-b02630f7a6c2`, `b5370a82-a60a-7be2-9a7e-54525b4fb3b2`, and 49 more.
- `step-1-engine/sales.revenue.ordered.prod004` = "19466.46"
  - You see it: KPI tile "Revenue by basket": that basket's line. REST: GET /v1/kpis, the item named "Revenue by basket", rows[] of that basket, field value.
  - Rows of `data/second/salesOrderLines.csv` (column `ID`, 325 in all): every sales order line of PROD004, shipped or not. Keys: `b3d0c424-4d55-0c43-3b55-b68e43798127-10`, `4575c6b4-f6c0-2c4d-b7c3-55572edae5db-20`, `39f4f70b-f5ce-365d-7b9d-230802685125-20`, and 322 more.

## 5. Need

Rule: The baskets needed through the horizon: the demand forecast spread over its days, plus the open sales order lines on their requested days, by week (need.need).

Figures in the group: 2.

- `step-2a-engine/need.forecast.baskets` = 3392
  - You see it: Decision "Order the parts that will run short", the fact "Baskets needed through", its forecast count. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/demandPlan.csv` (column `ID`, 48 in all): the forecast rows whose period reaches the window; each is spread evenly over its days and only the days from the as-of date through the horizon count. Keys: `301ba988-d78f-52f4-3b2a-55b3736ebf51`, `d85328b6-dec5-c1ad-968a-81be8cda80a3`, `50806f01-6a4c-a284-1449-056106faadb1`, and 45 more.
- `step-2a-engine/need.open-orders.baskets` = 401
  - You see it: The same fact, its count on open sales orders. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/salesOrderLines.csv` (column `ID`, 369 in all): the lines of open or part-shipped orders that no shipment line ships and that are needed by the horizon (RequestShipDate, or the as-of date when it is earlier). Keys: `c139b9cf-aae6-cb0b-6400-7c92264f5eb0-20`, `54cf84f6-b8a2-9399-1f72-117e1421f678-20`, `54cf84f6-b8a2-9399-1f72-117e1421f678-30`, and 366 more.

## 6. Supply against need

Rule: The supply simulation (supply.supply): which parts run short against need and which are covered, and what is on order for the covered parts.

Figures in the group: 5.

- `step-2a-engine/supply.covered.on-order.lines` = 75
  - You see it: Decision "Stop buying parts that are already covered", the fact "On order for ... that are already covered". REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/purchaseOrderLines.csv` (column `ID`, 75 in all): the lines on order of the covered parts: open or part-shipped order, line not Cancelled, quantity not yet on a supply shipment line, and a requested delivery inside the window. Keys: `2d60b0d8-ba78-db67-70aa-7ef5b13c1ed3-20`, `47cd6aa2-cb0b-d95d-7bf4-5fdc853f2413-20`, `65dd17f2-2956-49bd-7d40-f0297065edb7-20`, and 72 more.
- `step-2a-engine/supply.covered.on-order.units` = 20400
  - You see it: The same fact. REST: as above, facts[], field sentence.
  - Rows: the same as the figure above.

## 7. Stop buying

Rule: The covered parts, their purchase order lines that can still be stopped (nothing shipped, the order open, its ship date ahead) with their units and value, what stays on order, and the decision's deadline (kinds.stop_buying).

Figures in the group: 6.

- `stop-buying/stop-buying.stoppable.lines` = 69
  - You see it: Decision "Stop buying parts that are already covered", the fact on the lines that can still be stopped. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/purchaseOrderLines.csv` (column `ID`, 69 in all): the lines on order of the covered parts that nothing has shipped, on an Open order whose requested ship date is after the as-of date. Keys: `e94ac3a0-7ea5-4807-35d7-1da005e2e5e8-10`, `e94ac3a0-7ea5-4807-35d7-1da005e2e5e8-20`, `d463576e-2043-3812-7fd6-fcfdb42b1eb9-10`, and 66 more.
- `stop-buying/stop-buying.stoppable.value` = "79259.50"
  - You see it: The same decision, the value of those lines. REST: GET /v1/decisions/{uid}, options[], field amount.
  - Rows: the same as the figure above.

## 8. Remove expired stock

Rule: The expired lots in stock, split into those Confirm removes and the packaging lots it leaves out (jobs.remove_expired_stock).

Figures in the group: 9.

- `remove-expired-stock/removed.units` = 804
  - You see it: Jobs strip, "Remove expired stock": its figures and "See the lots". REST: GET /v1/strip, jobs[] of that kind, field figures; GET /v1/strip/{uid}/rows.
  - Rows of `data/second/productInventory.csv` (column `id`, 10 in all): the expired lots (ExpirationDate before the as-of date) whose product Category in products.csv is not Packaging. Keys: `43c1ef62-bed7-760b-1bc1-537d82e66b1d`, `7c68d11c-0462-b19a-88fa-e168a01d9d30`, `f3fdfbe3-cb63-74a2-330b-abd53f941ef5`, `212d7797-0820-e869-16f6-6dbd7d0b6da5`, `81ee476c-0ee2-4bf5-8010-7138afef1ac1`, `823647d0-b856-aece-8501-bcaa9bdcc7f7`, `bdf6c6c8-9ce5-c1e9-07a8-ad235310fbc7`, `d847a872-2ad5-b896-ac17-4911eda92bb4`, `5ec8e9d7-a018-148a-40d5-10fd880e180b`, `f9d36e2e-2676-a183-ade8-9793ed004c2c`.
- `remove-expired-stock/left-out.units` = 195
  - You see it: The same job, the left-out rows with the packaging note. REST: GET /v1/strip/{uid}/rows, rows[] of kind left-out.
  - Rows of `data/second/productInventory.csv` (column `id`, 1 in all): the expired lots whose product Category in products.csv is Packaging. Keys: `57a92bdf-0930-6f65-a1d6-f5f2e3c043a9`.

## 9. Pack first

Rule: The lots that ship now at the minimum days but could no longer ship a week later, and the units this week's need uses of them (jobs.pack_first_list).

Figures in the group: 10.

- `pack-first-list/pack-first-list.lots` = 6
  - You see it: Jobs strip, "Pack these lots first this week": its figures line and "See the lots". REST: GET /v1/strip, jobs[] of that kind, field figures; GET /v1/strip/{uid}/rows.
  - Rows of `data/second/productInventory.csv` (column `id`, 6 in all): the lots of quantity above 0 that can ship on the as-of date at the minimum days and can no longer ship a week later (ExpirationDate after the as-of date plus the minimum days, and not after that day plus a week). Keys: `13c4be39-cbdc-ee0d-3cf9-c6230c607fe9`, `7925de5f-ce7b-351f-bf38-0f9294b0cd98`, `b312bb95-abd2-4a27-c48d-dfeddcc1afb6`, `1a71580d-dede-7de6-6a6e-3e3d65962569`, `7aac3fa2-4c5b-c5d1-6703-d54d41f2b2f3`, `cd9454e3-55d2-ca7c-c736-66c4cef1bdf6`.
- `pack-first-list/pack-first-list.units` = 1814
  - You see it: The same job, its units. REST: GET /v1/strip, jobs[] of that kind, field sentence.
  - Rows: the same as the figure above.

## 10. Move suppliers

Rule: The suppliers below the on-time line, the lines on order with them (and those past their requested ship date), what moving those lines to the chosen supplier does to lateness, and the decision's deadline, money at risk and recommendation (kinds.move_suppliers).

Figures in the group: 13.

- `move-suppliers/move-suppliers.unreliable` = "SUP-0001 SUP-0006"
  - You see it: Decision "Move orders away from unreliable suppliers", its supplier facts, one per supplier, which name each supplier (suppliers.csv gives the name of each id). REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/suppliers.csv` (column `ID`, 2 in all): the suppliers whose on-time share, worked from their supply shipments, is below the plug-in's line. Keys: `SUP-0001`, `SUP-0006`.
- `move-suppliers/move-suppliers.move-all.lines` = 25
  - You see it: The same decision, the option "Move all lines". REST: GET /v1/decisions/{uid}, options[] with that id, field name and notes.
  - Rows of `data/second/purchaseOrderLines.csv` (column `ID`, 25 in all): every line on order with those suppliers (open or part-shipped order, line not Cancelled, quantity not yet on a supply shipment line). Keys: `47cd6aa2-cb0b-d95d-7bf4-5fdc853f2413-20`, `841de279-8cce-821d-e350-40a4280c7cfd-20`, `d463576e-2043-3812-7fd6-fcfdb42b1eb9-10`, and 22 more.

## 11. Short today

Rule: The part that is short today against the lines due today, the two ways to pack what is on hand (by revenue per unit and oldest order first) with what ships and what waits under each, the part's shipments on the way, overdue and already chased, and the decision's deadline, money at risk and recommendation (today.parts_short_today, kinds.short_today).

Figures in the group: 24.

- `short-today/short-today.part011.on-hand` = 133
  - You see it: Decision on the short-today part, the fact on its stock ("... on hand"). REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/productInventory.csv` (column `id`, 4 in all): the lots of PART011 with quantity above 0 (the part that is short today). Keys: `f3d05037-d3dd-2aa5-40a7-783e43476c2a`, `f9d36e2e-2676-a183-ade8-9793ed004c2c`, `098bbbbf-a186-d5c2-53df-5e656cb13cd1`, `b8b72aa9-eaaa-6481-1c4f-ab7b74c472bb`.
- `step-3-engine/short-today.lines` = 89
  - You see it: The same decision, the fact on the lines due today. REST: GET /v1/decisions/{uid}, facts[], field sentence.
  - Rows of `data/second/salesOrderLines.csv` (column `ID`, 89 in all): the unshipped sales order lines needed on the as-of date: the order is open or part-shipped and its RequestShipDate is that day, earlier, or empty. Keys: `7e4d42a8-4a7b-d3cc-0801-47e0bc3b4858-20`, `2ad7e7fd-f040-33eb-53c5-ff92ab389612-20`, `d9e46a16-e110-1f9c-15a5-b02630f7a6c2-20`, and 86 more.

## 12. Order short parts

Rule: For each part that runs short: the units and cost of ordering the whole shortfall and of ordering through the cautious date, its delivery and the day to order by, the baskets it leaves unbuilt and their revenue, and whether it is too soon to order; for the decision, what each option leaves at risk, its deadline, money at risk and recommendation (kinds.order_short_parts, ordering.order_by_date).

Figures in the group: 33.

- `order-short-parts/order-short-parts.part009.full` = 1579
  - You see it: Decision "Order the parts that will run short", the fact on that part. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/productInventory.csv` (column `id`, 7 in all): the lots of PART009 on hand. Keys: `df35dbde-4744-ebc7-c85a-6444b626ad95`, `61f3fbc8-4660-4223-25f9-7b80ed6e4725`, `d6ae4cae-7340-987e-49a0-fbf7590433bd`, `76a4d6e5-94a1-34c1-bec9-e31ec13733aa`, `1a71580d-dede-7de6-6a6e-3e3d65962569`, `9d13b2fb-890a-134e-55e6-775b80bbe14e`, `212d7797-0820-e869-16f6-6dbd7d0b6da5`.
  - Rows of `data/second/bom.csv` (column `bomid`, 3 in all): the bill of materials rows that put PART009 in a basket (not alternates). Keys: `BOM-0003`, `BOM-0007`, `BOM-0025`.
  - Rows of `data/second/demandPlan.csv` (column `ID`, 18 in all): the forecast rows of those baskets that reach the window. Keys: `301ba988-d78f-52f4-3b2a-55b3736ebf51`, `d85328b6-dec5-c1ad-968a-81be8cda80a3`, `50806f01-6a4c-a284-1449-056106faadb1`, and 15 more.
  - Rows of `data/second/salesOrderLines.csv` (column `ID`, 125 in all): the unshipped sales order lines of those baskets needed by the horizon. Keys: `c139b9cf-aae6-cb0b-6400-7c92264f5eb0-20`, `16a0dd4b-da79-8868-abf2-f3eec1a564bb-30`, `b124d5a7-e826-04a8-bfa3-3977ea9ab675-20`, and 122 more.
  - Rows of `data/second/purchaseOrderLines.csv` (column `ID`, 0 in all): the lines on order of PART009 that arrive in the window. Keys: none.
  - Rows of `data/second/supplyShipmentLines.csv` (column `ID`, 0 in all): the shipment lines of PART009 on shipments that have no DeliveryDate. Keys: none.
- `order-short-parts/order-short-parts.part009.full-cost` = "6631.80"
  - You see it: The same decision, the option "Order the full shortfall". REST: GET /v1/decisions/{uid}, options[] with that id, field amount.
  - Rows: the same as the figure above.

## 13. Order lead time and supplier choice

Rule: The order lead time is the days from an order's placed date to its delivery, read at the 9-in-10 place over every pair of a delivered shipment and a purchase order it ships (ordering.order_lead_time); the order goes to the supplier most often on time (ordering.supplier_choice).

Figures in the group: 2.

- `step-3-engine/order-lead-time.days` = 12
  - You see it: Install output only: its CHECK line.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 1 in all): the delivered shipment at the 9-in-10 place of the 528 (order, shipment) pairs, sorted by days from PlacedDate to DeliveryDate. Keys: `e631dd18-71cc-aab6-c003-eb0f9a08548b`.
  - Rows of `data/second/purchaseOrders.csv` (column `ID`, 1 in all): the purchase order of that pair. Keys: `791e0362-3a28-c319-dfef-728a3fabca4b`.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 528 in all): the sample: every delivered supply shipment, paired with the purchase orders its lines ship. Keys: `e55f2932-4c4e-848e-c647-fd61e37337bd`, `5829abea-b569-de7d-7b4e-2ad68533a4b3`, `1c884edf-9363-df4f-1988-754cffb9bf59`, and 525 more.
- `step-3-engine/supplier-choice.supplier` = "SUP-0004"
  - You see it: Decision "Order the parts that will run short", the fact "Orders go to", which names the supplier (suppliers.csv gives its name). REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.
  - Rows of `data/second/suppliers.csv` (column `ID`, 1 in all): the supplier with the highest on-time share (then the most deliveries, then the smaller id). Keys: `SUP-0004`.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 88 in all): its delivered shipments, which give that share. Keys: `652d29c9-82e4-00cc-9057-85270856b74b`, `61cb516d-c0b9-1a97-de13-66f29ba81a06`, `7c3bf3d1-da60-0eba-df32-0428ff96cca0`, and 85 more.
