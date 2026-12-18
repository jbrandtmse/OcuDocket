---
title: "PRD Addendum: OcuDocket"
status: final
created: 2026-11-28
updated: 2026-11-30
---

# PRD Addendum: OcuDocket

This addendum holds detail that supports `prd.md` and belongs to the architecture, the UX work, the stories, and the tests. It does not repeat the handoff (`docs/handoff/ocudocket-bmad-handoff.md`) or the brief's addendum. It points to them. It uses the PRD's glossary.

Where to look:

- For the tests and the stories: sections 1 to 4, the reference figures. Read "How to read these figures" in section 1 first.
- For anyone asking why the PRD chose as it did: section 5.
- For the architecture: sections 6 and 8.
- For the UX work: section 7.

## 1. Reference figures for the supplied dataset

These figures come from the data study of 2026-11-27, which analyzed the supplied dataset outside the product. The study is not in this repository, so the figures the PRD relies on are copied here. A figure audit on 2026-11-28 checked every one against the study, and added figures from the study's output files where the study's text gave only one date. On the same day the Contest Planner re-ran the study's scripts for December 11 with the comparison started on December 11. This PRD session ran them again from the study's database and got the same figures. The forward-looking December 11 figures below are from that re-run.

### How to read these figures

- **Reproduce or correct.** A test that computes one of these figures must reproduce it, or the story must record why the figure differs and correct it here. Unit and dollar figures in the study are rounded from fractional units, so a difference of one unit or one dollar is not an error.
- **The install compares them too.** Before it reports ready on the supplied dataset and the default as-of date, the install compares the reference figures with what OcuDocket works from the data in the instance, and stops if one differs (PRD, FR-32, FR-35).
- **Two dates.** Figures are given as of December 11, 2026, the default as-of date, and as of December 14, the Monday date. Every table puts December 11 first. The December 14 figures are for an install whose as-of date is set to the Monday date (PRD, FR-1).
- **One rule.** OcuDocket treats the as-of date as today from the start of the day (PRD, section 3). Every figure here follows that rule, on both dates. Figures that look forward compare supply with need day by day through the horizon, by the rules in the PRD's section 4.4.
- **The re-run of December 11.** The data study started its forward-looking comparison for December 11 on December 12, a day late. The first draft of this addendum marked those figures with †. They were re-run on 2026-11-28 from December 11, and no † figure is left. The table below shows what changed, for anyone who holds the earlier figures from the study, the brief, or the handoff.
- **What the tests check.** Every figure here was worked by the data study's own scripts, and OcuDocket's rules are the study's Python. So a test that reproduces these figures shows that the rules were carried over unchanged, on both dates, and no more than that. The figures are checked three ways (PRD, section 5): the rules must reproduce the figures here, every quantity that both a cube and the rules compute must agree on a live instance, and the second dataset's figures are compared with a copy that a person has reviewed once (PRD, FR-39).
- **Copies.** Some figures appear in more than one place, and a correction must reach each copy: $477,063 (sections 1.1 and 2.4), $96,134 (sections 2.4 and 4), $145,311.08 (sections 2.2 and 4), and the order-by date of December 14 (sections 2.2 and 4). The PRD repeats 5,906 units and $31,660 (FR-13), and 10,152 baskets, 212 Santas, and the dates of December 14, 21, and 27 and January 3 (FR-16). [AMENDED 2026-12-11, owner answer U-200: $145,311.08, was $145,315.20]

Two rules the study used, beyond those in the PRD's section 4.4:

- A sales order line is unshipped when its sales order is open or part-shipped and the line has no shipment line of quantity above 0. The 380 sales shipment lines of quantity 0 are ignored everywhere.
- A lot whose expiry date is the as-of date itself is not expired stock, and it cannot ship at any minimum days.

The day-by-day rules in the PRD's section 4.4 are the rules of the study's simulation, so a test can reproduce a short day or a saving from them.

What the re-run of December 11 changed:

| Figure | Worked a day late | Re-run from December 11 |
| --- | --- | --- |
| Demand forecast to the horizon | 10,007 baskets | 10,152 baskets |
| Santas: first short day | December 25 | December 14 for one day, December 22 for one day, and every day from December 24 |
| Santas: short by the horizon | 10,221 | 10,570 |
| Gingerbread Cookies: first short day | January 4 | January 4 |
| Gingerbread Cookies: short by the horizon | 4,496 | 4,660 |
| Order the full shortfall | $53,451.55 | $55,322.50 |
| Order nothing: Office Party Sharing Trays not built | 2,555, $140,520.07 | 2,643, $145,311.08 | [AMENDED 2026-12-11, Story 24.1, owner answer U-200: the engine's whole-unit Santas shortfall of 10,570 gives 2,642.5 trays x $54.99; was $145,315.20]
| Expires unused at 21 days | 100,954 units, $576,749 | 100,363 units, $573,197 |
| Expires unused at 14 days | 95,296 units, $545,832 | 94,457 units, $541,538 |
| Expires unused at 7 days | 89,319 units, $515,057 | 88,674 units, $511,343 |
| Expires unused at 0 days | 82,968 units, $481,045 | 82,233 units, $477,063 |
| Saved by 14 days | 5,658 units, $30,917 | 5,906 units, $31,660 |
| Saved by 7 days | 11,635 units, $61,692 | 11,689 units, $61,855 |
| Saved by packing until expiry | 17,985 units, $95,704 | 18,129 units, $96,134 |

The re-run left these unchanged: every figure that counts what exists on a date, the ten covered parts with their 212 lines and $415,894.50, the 172 lines and $343,457.50 that can still be stopped, and the candy cane figures.

### 1.1 Stock and expiry

| Figure | As of December 11 | As of December 14 |
| --- | --- | --- |
| Stock on hand | 122,783 units, $691,458, in 119 lots [corrected 2026-12-03, Story 2.1: the study counted one Candy Canes inventory row of quantity 0, which is never stock (AR-31, AD-4); it said 120 lots] | Unchanged |
| Expired stock | 8 lots, 5,091 units, $24,600.50 | 10 lots, 7,691 units, $34,520.50 |
| Not expired, expiring within 21 days | 54 lots, 64,569 units, $344,561.00, 52.6% of units | 55 lots, 65,426 units, $354,341.50, 53.3% |
| Shippable stock under the 3-week rule | 57 lots, 53,123 units, $322,296.75 | 54 lots, 49,666 units, $302,596.25 [lot counts corrected 2026-12-03, Story 2.1: the quantity-0 Candy Canes row is not stock; the study said 58 and 55 lots] |
| Shippable stock at a minimum days of 14 | 70,248 units | Not worked |
| Share of units expiring within 7, 14, 21, and 30 days | 17.7%, 38.6%, 52.6%, 59.3% | 27.2%, 43.8%, 53.3%, 64.5% |

- For December 11, the lots and units of the expired stock row and of the 21-day row were also checked on a live instance of the product.
- The 70,248 was worked for this PRD and reproduced by the figure audit: stock on hand (122,783) less expired stock (5,091) less stock that is not expired and expires within 14 days (47,444).

The lots of expired stock:

| Part | Units | Expired as of |
| --- | --- | --- |
| Chocolate Pretzels | 230 | December 11 |
| Milk Chocolate Truffles | 340 | December 11 |
| Gingerbread Cookies | 320 | December 11 |
| Gift Basket & Wrap Set | 1,766 | December 11 |
| Caramel Popcorn Tin | 1,725 | December 11 |
| Caramel Popcorn Tin | 90 | December 11 |
| Dark Chocolate Santas | 350 | December 11 |
| Granola Bars | 270 | December 11 |
| Cinnamon Almonds | 410 | December 14 |
| Granola Bars | 2,190 | December 14 |

Four more lots, holding 5,792 units, expire on December 14 itself and are not among the ten.

Stock that expires unused by the horizon, measured against need, for each minimum days:

| Minimum days | As of December 11 | As of December 14 |
| --- | --- | --- |
| 21 (the 3-week rule) | 100,363 units, $573,197 | 99,724 units, $574,904 |
| 14 | 94,457 units, $541,538 | 93,949 units, $543,269 |
| 7 | 88,674 units, $511,343 | 88,455 units, $514,249 |
| 0 (pack until expiry) | 82,233 units, $477,063 | 81,849 units, $479,391 |

### 1.2 Suppliers and deliveries

**The on-time share by supplier.** Delivered shipments only, against the requested delivery date.

| Supplier | Delivered | On time or early | Late | On-time share |
| --- | --- | --- | --- | --- |
| North Pole Confections | 304 | 287 | 17 | 94.4% |
| Golden Oven Bakery | 292 | 186 | 106 | 63.7% |
| Cocoa Ridge Chocolatiers | 276 | 247 | 29 | 89.5% |
| Harvest Hollow Nut Co. | 259 | 240 | 19 | 92.7% |
| Prairie Crunch Snacks | 267 | 159 | 108 | 59.6% |
| Ribbon & Box Packaging | 269 | 262 | 7 | 97.4% |

- Pooled: Golden Oven Bakery and Prairie Crunch Snacks are late on 214 of 559 deliveries (38.3%). The other four are late on 72 of 1,108 (6.5%). The pooled figures were also checked on a live instance.
- When the delivered shipments are grouped by ship date, there is no week in which a supplier gets worse. When they are grouped by delivery week, the last week falsely shows both unreliable suppliers getting worse.

**Shipments on the way.** These figures count what is on the way on each date.

| Figure | As of December 11 | As of December 14 |
| --- | --- | --- |
| Shipments on the way | 110 shipments, 48,855 units, $271,233 | Unchanged |
| Overdue shipments (on the way 7 days or more) | 18 shipments, 9,507 units, $50,882.50 | 41 shipments, 20,884 units, $117,745 |
| On the way, past the requested delivery date | 23 shipments, 13,180 units, $77,960 | 42 shipments, 22,290 units, $126,382.50 |

**Facts behind the PRD's rules.**

- Lateness is at most 6 days. Every supplier supplies all 16 parts at the same price.
- No delivered shipment ever took more than 7 days. This figure sets when a shipment on the way counts as an overdue shipment.
- 9 in 10 purchase orders were delivered within 8 days of being placed. This figure sets how far the order-by date falls before the first short day.
- The longest delivery from the warehouse to a store took 4 days. This figure sets the shelf life each minimum days leaves stores.
- The back-test of the estimated arrival, on the 1,667 delivered shipments:

| Method | Mean absolute error in days |
| --- | --- |
| Ship date plus 3 days | 1.43 |
| Requested delivery date plus the supplier's median days early or late | 1.77 |
| The ETA field | 2.09 |
| The requested delivery date | 2.19 |
| The committed date | 2.26 |

### 1.3 Sales side

| Figure | As of December 11 | As of December 14 |
| --- | --- | --- |
| Unshipped sales order lines | 916 lines on 504 sales orders, $46,320.84 | Unchanged |
| Late sales orders: not fully shipped, requested ship date before the as-of date | 94 | 134 |
| Late sales orders, also counting sales orders due on the as-of date | 113 | Not worked |
| Sales orders not fully delivered, requested delivery date passed | 91 | 163 |
| Sales order lines due on or before the as-of date | 139 | 202 |

- Revenue: ordered $361,968.39, shipped $315,647.55, delivered $293,846.90, open $46,320.84. The study does not give revenue by basket. The tests establish it, and the baskets must add up to the ordered total.
- The demand forecast from the as-of date to the horizon is 10,152 baskets as of December 11 and 9,717 as of December 14. The open sales orders hold 916 baskets, one on each unshipped sales order line. That ratio, about 11 to 1, is the "about ten times" of the PRD's section 1.1.

### 1.4 Soft goods

Part categories in the data: Cookies (four parts), Candy (two), Chocolate (two), and Beverage, Nuts, Snacks, and Packaging. The data has no zones, no sensitivity flag, and no humidity readings. All stock sits at one location, at the warehouse coordinates 40.264070, -76.795410.

| Category | Lots | Units on hand | Value |
| --- | --- | --- | --- |
| Cookies | 32 | 36,122 | $185,382.25 |
| Candy | 14 | 7,929 | $47,329.00 |
| Chocolate | 17 | 18,658 | $153,500.50 |

Cookies and Candy together, the default soft goods, are 44,051 units worth $232,711.25 on hand. Their shippable stock, which is what a storm warning shows:

| Category | Shippable as of December 11 | Shippable as of December 14 |
| --- | --- | --- |
| Cookies | 12,783 units, $67,451.00 | 12,690 units, $67,032.50 |
| Candy | 4,040 units, $23,995.00 | 2,480 units, $14,635.00 |
| Together | 16,823 units, $91,446.00 | 15,170 units, $81,667.50 |

The December 11 column was worked for this PRD and reproduced by the figure audit. Cookies: Butter Sugar Cookies 9,400, Gingerbread Cookies 233, Gingerbread House Kit 480, and Shortbread Tin 2,670. Candy: Candy Canes 70 and Peppermint Bark 3,970.

## 2. The five decisions: options and figures

Each table gives December 11, the default as-of date, first and December 14, the Monday date, second.

### 2.1 Short today: candy canes (FR-15)

| Figure | As of December 11 | As of December 14 |
| --- | --- | --- |
| On hand | 70 | Unchanged |
| Needed by the sales order lines due | 86 | 133 |
| Sales order lines due on or before the as-of date | 139 | 202 |
| Pack by revenue per unit of Candy Canes (12 ct) | 131 ship ($6,733.69), 8 wait ($279.92) | 170 ship ($8,898.30), 32 wait ($1,119.68) [AMENDED 2026-12-12, Story 32.3, U-208/U-206] |
| Pack the oldest first (the leave-as-is option) | 129 ship ($6,513.71), 10 wait on 9 sales orders ($499.90) | 166 ship ($8,228.34), 36 wait on 29 sales orders ($1,789.64) |
| More revenue shipped by the first option | $219.98 | $669.96 |

Shipments on the way that carry candy canes:

- As of December 11: ten shipments carry 2,448. Two of them, with 650, are due on or before December 11. One, with 440, is past its requested delivery date, and it is the only overdue shipment among them.
- As of December 14: six shipments with 1,737 are due, and none had arrived by the snapshot date. The four oldest carry 1,047, and any one of them covers the gap of 63.
- The brief's sentence "six overdue shipments carry 1,737 more" is the December 14 figure. It should not be reused as a December 11 figure.

### 2.2 Order short parts (FR-16)

The short parts are Dark Chocolate Santas and Gingerbread Cookies. No other part runs short when requested dates are met. The whole demand forecast needs 19,660 Santas against 620 units in stock that are not expired and 1,898 on the way (checked on a live instance). Through the horizon, as of December 11, need is 18,220 Santas against a supply of 7,650: 380 in shippable stock, 1,898 on the way, and 5,372 on order. For Gingerbread Cookies, need is 11,243 against a supply of 6,583: 233, 2,541, and 3,809.

| Figure | As of December 11 | As of December 14 |
| --- | --- | --- |
| Santas: first short day | December 14, for one day | December 26 |
| Santas: the short day the order-by date is worked from | December 22 | December 26 |
| Santas: order-by date | December 14 | December 18 |
| Santas: requested delivery date of the order | December 21 | December 25 |
| Santas: short by the horizon | 10,570 | 9,524 |
| Gingerbread Cookies: first short day | January 4 | January 6 |
| Gingerbread Cookies: order-by date | December 27 | December 29 |
| Gingerbread Cookies: requested delivery date of the order | January 3 | January 5 |
| Gingerbread Cookies: short by the horizon | 4,660 | 4,261 |
| Order the full shortfall | $55,322.50: $34,352.50 for Santas and $20,970.00 for Gingerbread Cookies | $50,128.47 |
| Order nothing: Office Party Sharing Trays not built | 2,643, $145,311.08 | About 2,381, $130,934 | [AMENDED 2026-12-11, Story 24.1, owner answer U-200: the engine's whole-unit Santas shortfall of 10,570 gives 2,642.5 trays x $54.99; was $145,315.20]
| The cautious option: the Santas' unmet need at the end of December 31 | 2,014, about $6,545 | Not worked |
| The study's "December only" order, which runs to January 3 | 2,647 Santas, about $8,603 | 1,601 Santas, about $5,203 |

Dark Chocolate Santas day by day, as of December 11:

| Day | Need | Deliveries counted | Stock that can ship, after packing | Short |
| --- | --- | --- | --- | --- |
| Friday, December 11 | 432 | 110 | 58 | 0 |
| Saturday, December 12 | 305 | 690 | 443 | 0 |
| Sunday, December 13 | 308 | 0 | 134 | 0 |
| Monday, December 14 | 346 | 0 | 0 | 212 |
| Tuesday, December 15 | 354 | 790 | 224 | 0 |
| Monday, December 21 | 248 | 0 | 165 | 0 |
| Tuesday, December 22 | 286 | 0 | 0 | 121 |
| Wednesday, December 23 | 360 | 500 | 19 | 0 |
| Thursday, December 24 | 353 | 0 | 0 | 335 |

December 16 to 20 have no short day. From December 24 on, every day is a short day, and the unmet need reaches 10,570 by the horizon.

- **How the order-by dates follow from the rule** (PRD, section 3). The order lead time is 8 days, so as of December 11 an order cannot be counted on before December 19. The Santas' short day of December 14 cannot be prevented, and the first one that can is December 22. So the order-by date is December 14 and the requested delivery date is December 21. As of December 14 the first short day, December 26, can still be prevented, and the rule gives the study's dates.
- **The short day of December 14.** It is shown on the decision as a fact: short by 212 for one day, ordering cannot help, and the deliveries due on December 15 close it. One of the overdue shipments in section 3 carries 110 Santas, so the job of chasing overdue shipments already points at it.
- **Why that short day is missing as of December 14.** The dataset cannot know what was packed or received after the snapshot date. As of December 14, stock is still the snapshot's, and every delivery due by then counts on December 14.
- **The cautious option.** The study's "December only" order covers to January 3, the end of its week. The PRD's cautious option orders through the end of the current month. Its December 11 figure, 2,014 Santas, is read from the re-run's day-by-day output and not from a run of its own, so the tests establish it. No Gingerbread Cookies are short before January 4, so the cautious option orders none.
- In the December 14 column, the study's dollar amounts for the Santa orders differ from quantity times unit cost ($3.25) by about a dollar.
- By the PRD's rule the order goes to Ribbon & Box Packaging, which has the highest on-time share (97.4%). North Pole Confections is next (94.4%). For Santa deliveries alone, the study counts 0 late of 25 for the first and 2 late of 31 for the second.
- Supplier lateness does not create a new short part. At its worst on record it adds 380 Santas and 560 Gingerbread Cookies to the shortfall. As of December 11 it brings the Santas' first short day forward from December 14 to December 13, and the Gingerbread Cookies' from January 4 to January 1.

### 2.3 Stop buying what is already covered (FR-14)

- The ten covered parts: Peppermint Bark, Gingerbread House Kit, Shortbread Tin, Milk Chocolate Truffles, Hot Cocoa Mix, Cinnamon Almonds, Honey Cashews, Mixed Holiday Nuts, Caramel Popcorn Tin, and Granola Bars.
- On order for them, on both dates: 212 purchase order lines, 57,611 units, $415,894.50. Of these, 180 lines (50,390 units, $356,227.50) are on purchase orders with nothing shipped, and 32 lines (7,221 units, $59,667.00) are on part-shipped purchase orders.
- If everything arrives, these parts end January at 4,906 to 10,460 units each.

| Figure | As of December 11 | As of December 14 |
| --- | --- | --- |
| Lines that can still be stopped | 172 lines, 48,640 units, $343,457.50 | 166 lines, 46,640 units, $329,175 |
| Earliest requested ship date among them | December 13 | Not worked |
| Left on order for covered parts if those lines are canceled or deferred | $72,437.00 | $86,719.50 |

The options: cancel the lines that can still be stopped, defer them to after the horizon so that they arrive in February, or keep everything, in which case $415,894.50 arrives for parts that are already losing stock to expiry. These parts stay covered even if the demand forecast is too high, because cover is measured against the forecast.

### 2.4 Keep or relax the shipping rule (FR-13)

Savings against keeping 21 days. The December 11 column is from the re-run of 2026-11-28. The December 14 column is from the study's text.

| Option | Saves, as of December 11 | Saves, as of December 14 |
| --- | --- | --- |
| Keep 21 days | Nothing | Nothing |
| 14 days | 5,906 units, $31,660 | 5,776 units, $31,636 |
| 7 days | 11,689 units, $61,855 | 11,269 units, $60,655 |
| Pack until expiry | 18,129 units, $96,134 | 17,876 units, $95,513 |

- The longest delivery to a store took 4 days, so 14 days leaves stores at least 10 days, 7 days leaves 3, and packing until expiry leaves none.
- OcuDocket recommends keeping 21 days (section 5.1). The study recommended 14.
- No minimum days saves the remaining $477,063 as of December 11. Saving it needs an outlet the data does not describe.

### 2.5 Move work between suppliers (FR-17)

These figures hold on both dates, except where a date is named.

| Option | Purchase order lines | Units | Value | Lines expected late |
| --- | --- | --- | --- | --- |
| Move the lines for short parts and for parts short today | 12 | 2,302 | $8,233 | Not worked |
| Move all lines on order with the two unreliable suppliers | 80 | 20,668 | $131,166.50 | About 2 [AMENDED 2026-12-12, Story 25.1, owner answer U-204: every moved line goes to the supplier FR-16 would choose (SUP-0006, 262 of 269 on time), so 80 x 7/269 = 2.08; was about 5] |
| Leave as is | 0 | 0 | $0 | About 30 |

- Of the 12 lines, four are for candy canes (1,063 units, $2,657.50) and eight for Gingerbread Cookies (1,239 units, $5,575.50). No Santa line sits with either supplier.
- As of December 11, 16 of the 80 lines are already past their requested ship date. The earliest requested ship date after December 11 is December 12.
- Price and parts are identical in the data, so a move costs nothing on paper.

## 3. The strip: figures

- **Remove expired stock (FR-19).** The lots in section 1.1. The Gift Basket & Wrap Set lot of 1,766 ($5,298) is packaging with an expiry date, which may be a data error worth asking about. Confirm leaves that lot in place and removes the others. As of December 11 that is 7 lots, 3,325 units, $19,302.50, which is the job's figure and its amount. As of December 14 it is 9 lots, 5,925 units, $29,222.50. Both are section 1.1's figures for expired stock less that lot.
- **Chase overdue shipments (FR-21).** 18 as of December 11. Four carry a short part or a part short today: 440 candy canes, 310 and 400 Gingerbread Cookies, and 110 Santas.
- **Pack-first list (FR-20), as of December 11** (December 11 to 17): 5 lots, 4,457 units, $28,178.00. They are the three lots that leave shippable stock by December 14 (1,560, 1,804, and 93 units) and the first two of the December 14 list (810 and 190 units). The figure audit worked this list from the study's database. Need is expected to use 308 of these units before they leave shippable stock (re-run of 2026-11-28).
- **Pack-first list (FR-20), as of December 14** (December 14 to 20): 14 lots, 12,897 units, $86,743. This week's need uses 3,424 units. The rest leave shippable stock unless the minimum days changes.
- **Storm warning (FR-22).** The data supports only the exposure figure in section 1.4. The options (move, cover, pack first) cannot be costed from the data. The weather forecast is for outdoor air, and the data has no reading from inside the warehouse.

## 4. The expected order of the decision list

This is the order on a fresh install of the supplied dataset, as of December 11, the default as-of date, by the rules in the PRD's section 4.4.

| Position | Decision | Deadline | Deadline group | Money at risk |
| --- | --- | --- | --- | --- |
| 1 | Short today: candy canes | December 11 | Today | $499.90 |
| 2 | Stop buying | December 13 | This week | $343,457.50 |
| 3 | Order short parts | December 14 | This week | $145,311.08 | [AMENDED 2026-12-11, Story 24.1, owner answer U-200: the engine's whole-unit Santas shortfall of 10,570 gives 2,642.5 trays x $54.99; was $145,315.20]
| 4 | Move suppliers | December 12 | This week | $131,166.50 |
| 5 | Shipping rule | December 12 | This week | $96,134 |

- Positions 3 and 4 are $14,149 apart. If a rule changes, their order is the one most likely to change.
- With build steps 0 to 2a only, the decision list holds positions 2 and 5, and nothing is due today.

## 5. Choices made in this PRD

Section 12 of the PRD records each decision in one line. This section adds what was turned down. It covers the decisions the owner made before the UX work, the later ones where something was turned down, and the defaults where another choice was seriously considered. The decisions of 2026-11-30 have no table here, and neither have the earlier decisions they replaced: what each replaced is in the "Was" column of the PRD's section 12, and what each gives up is in `simplifications.md`, in the architecture folder.

### 5.1 Decided by the owner, one at a time

The owner decided these on 2026-11-28. "Changed" marks where the owner overruled the draft.

| Topic | Decided | Turned down, and what it offered |
| --- | --- | --- |
| The shipping rule's recommended option | Keep 21 days. Changed. | Recommending 14 days, as the data study does: the reasoning can be checked, but it sets OcuDocket against a rule the contest gives. |
| A relaxed shipping rule | It stays until Sam changes it. | A rule that ends by itself on a date: the saving shown would no longer match one minimum days, and the decision would need a second date. |
| The strip | Backed by the product's issues. | Jobs outside the issue flow: less work and no difference on Sam's screen, but the product would not know about them. |
| Weather | The recorded sample beside live readings. | Live weather only: task 3 could not be checked on a dry day, and the tests would depend on the weather. |
| The MCP server's shape | Six tools, including Approve. | Read-only tools: less to build and test, and an assistant could not act on a misheard instruction. |
| When the product's data API cannot make a change | The option is redesigned or dropped. Changed. The test in section 8 found no change the API cannot make. | Two fallbacks: first a direct write to the product's tables and, if that failed, a change kept only in OcuDocket's own record. They would have kept every option alive if the API refused a change. |

### 5.2 Accepted by the owner as written

The owner accepted these on 2026-11-28. Each was an assumption in the draft.

| Was | Topic | Chosen, and why | Turned down, and why |
| --- | --- | --- | --- |
| A-1 | What "as of" a date means | Today, from the start of the day. It is the one rule that reproduces the study's December 11 counts and all of its December 14 figures. | The close of the day, with work starting the next day: it reproduces the study's forward-looking December 11 figures and none of its December 14 figures. |
| A-6 | The leave-as-is option | Every decision has one. A deliberate "no" is then on record like any other choice. | A separate way to set a decision aside: the decision would be neither made nor refused. |
| A-8 | The order of the decision list | The deadline and money at risk rules in the PRD's section 4.4, with "this week" as 1 to 7 days after the as-of date. They put the candy canes decision alone under "today" and order the rest by money at risk, as the brief intends. | Deadlines that count ship dates already past: three decisions would fall under "today", and the two largest would sit above the candy canes decision. |
| A-9 | The other recommended options | A rule for each kind, and orders to the supplier with the highest on-time share. They follow the data study and are stated as rules, so they run on another dataset too. | Orders to the supplier with the best record for the one part: that record rests on 25 to 31 deliveries each, too few to tell suppliers apart. |
| A-10 | Short parts | One decision for all short parts. The earliest order-by date sets its deadline. | One decision per part: the supplied dataset would show six decisions where the brief names five. |
| A-11 | Short today | Two packing orders, a pack list, and chased marks. The data has nothing else to change for a part that is short today, because ordering cannot help. | Recording what was packed: OcuDocket does not run the floor. |
| A-13 | The default of the next-expiring-lot API | Always 21 days, as the contest states it. The response says when the current setting differs. | Following the current setting: on the online demo, any visitor who relaxed the rule would change what the README's example returns. |
| A-14 | Arrivals | Planning counts a shipment on its requested delivery date. The estimated arrival shown is the ship date plus 3 days. | One rule for both: planning on the estimated arrival would move every forward-looking figure away from the study, and the reference figures could no longer be reproduced. One rule for both is a sound later improvement. |

### 5.3 Defaults that can change later

These two stay tagged in the PRD. They are listed because another choice was considered.

| Tag | Topic | Chosen | Turned down, and why |
| --- | --- | --- | --- |
| A-20 | When to ask before applying | Amounts of $10,000 or more, for decisions and jobs. | Every decision: it slows the demo script for no gain on small amounts. |
| A-26 | Which settings Sam can change | The minimum days only. | Soft goods and the humidity threshold too: on the online demo any visitor could hide the storm warning from the next one. |

### 5.4 Approved by the owner from the Contest Planner's review

The Contest Planner reviewed the committed PRD on 2026-11-28, and the owner approved its recommendations as a whole.

| Topic | Approved | Turned down, and why |
| --- | --- | --- |
| The order-by date | It is worked from the first short day that an order placed on the as-of date can still prevent. | The first short day less 8 days, as first written. Started on December 11, the comparison shows the Santas short on December 14. The order-by date would then be December 6, the decision would sit under "today" above the candy canes, and its order could not arrive by December 13. |
| The storm warning's default | 90% relative humidity or more for at least 12 hours in a row. | 80% with any run of hours: outdoor humidity passes 80% on most nights at the warehouse (table below), so the storm warning would be on almost always and Sam would stop reading it. 65%, turned down in the first draft: 62 of 72 forecast hours were at 65% or more. |

The evidence for the storm warning's default is hourly outdoor humidity at the warehouse coordinates, in local time, from the free weather source the handoff names. The Contest Planner worked these figures, and this PRD session reproduced them on 2026-11-28.

| Threshold | September 28 to November 30, 2026: days with such an hour | December 2025: days with such an hour | December 2025: periods of 12 hours or more |
| --- | --- | --- | --- |
| 80% | 53 of 64 | 22 of 31 | 6 |
| 85% | 43 of 64 | 19 of 31 | 5 |
| 90% | 32 of 64 | 14 of 31 | 5 |
| 95% | 13 of 64 | 10 of 31 | 1 |

- The last three days of the 2026 period were forecast values when the figures were worked.
- At the new default, December 2025 had five humid periods, of 12 to 18 hours each. September 28 to November 30, 2026, had two, both in early October. So the live weather feed may show no storm warning for weeks, and the recorded sample carries the README's step for task 3 and task check 3 (PRD, FR-30).

### 5.5 Decided by the owner in the UX work

The owner made these rulings on 2026-11-28, after the PRD was finished. The record is the UX folder's `.memlog.md`. The one ruling of 2026-11-29, on touch targets, turned nothing down and is in the PRD's section 12 only.

| Topic | Decided | Turned down |
| --- | --- | --- |
| The form factor | Tablet first, as the PRD says. | Laptop first for the jurors, which the UX facilitator recommended. Jurors on a laptop see the tablet-shaped screen. |
| Where the guide shows | On by default on every install. | Off by default on an install from the IPM package, as the UX draft had it. |
| The decision the demo script opens | "Stop buying" while it is open, whichever build steps are complete. | The first decision on the decision list. With build step 3 that is the candy canes decision, whose Approve names no figure that moved. |
| The guide's button | It opens a part of Sam's screen and never approves. | A button that only points at the next control. It cost a press and a jump of the page at five of the eight steps. |
| The shared online demo | One instance. | A separate copy for each visitor. |
| A changed figure | A fading background and a label in words. | Nothing moves but the progress line, as the UX draft had it. |

### 5.6 Decided by the owner from the open questions of the UX work

The owner answered these on 2026-11-29, one at a time. Where no alternative was seriously considered, the decision is in the PRD's section 12 only.

| Topic | Decided | Turned down |
| --- | --- | --- |
| "Short today" | No amount. | The revenue of the sales order lines that wait. On the second dataset that could be a large amount, and the decision would ask before a plan that changes no stock. |
| The job that changes no stock | No amount. | Counting the value involved. Chasing the 18 overdue shipments, worth $50,882.50, would then ask first. |
| Signing out | Sam can sign out. | No sign-out control, which was recommended as the least to build. |
| Task checks on other data | They compare nothing. | Comparing with the December 14 figures and with the second dataset's expected figures: two more sets of expected answers to keep, late in the plan. |
| The API contract's list | It names every call Sam's screen needs. | Leaving the list to the architecture. A list of examples, with the machine-readable contract as the complete one. |
| "One step" | One tap or one press, with scrolling not counted. | A control that must be visible without scrolling. The four ways into the tasks would have to move into the first view. |
| The pack list's fields | Eight fields. | Five fields, enough to pack from. Sam could not see on the pack list why one line ships before another. |

### 5.7 Approved by the owner from the Contest Planner's review of the UX documents

The Contest Planner reviewed the UX documents on 2026-11-29, and the owner approved these two recommendations.

| Topic | Approved | Turned down, and why |
| --- | --- | --- |
| Sam's screen with the guide hidden | No contest wording shows. | Keeping the task checks as they are with the guide hidden: a warehouse has no README, and the guide's finish invites a juror to look at the screen as Sam would see it. |
| The timed reset | No reset is due while nothing has changed. | A reset every 30 minutes on the clock: the UX work's walk-through found that it interrupts about one online juror in seven, and a reset of data nobody has changed repairs nothing. |

## 6. Notes for the architecture

The PRD states capabilities. The table lists the mechanism questions it leaves to the architecture and where the evidence for each is. Where a note states a decision of 2026-11-30, the PRD's section 12 has its date and what it replaced.

| Topic | Where the evidence is |
| --- | --- |
| How the product's issue flow works, and the rules for building on it | Handoff, section 5 |
| One issue per decision: the two ways that worked. Each decision is raised once between resets, so none has to come back. | Handoff, section 5: the rule on one issue per KPI and record, and the last rule |
| Platform facts for each of the four tasks: the missing purchase order cube, how KPI values are rounded, one member key per KPI condition, the data model API that only creates, the IRIS BI setting | Handoff, section 4, third column |
| The image, the license, and what the install must do | Handoff, section 6, "The image" and "What the installer must do" |
| Data traps | Handoff, section 6, "Data traps" |
| Packaging: the InterSystems Package Manager is not preinstalled, how Python packages install, no Node.js in the image | Handoff, section 6, "Packaging and extras" |
| How Sam's screen is served | Handoff, section 9, question 4 |
| The MCP server: tools, where it runs | Handoff, sections 6 and 8, and section 9, questions 8 to 10 |

Points the handoff does not hold:

- **Actions and all-or-nothing** (PRD, section 6.1 and FR-10). Section 8 has the test of each change and its reverse, and what the architecture must do because of it. The reverse is what puts a row back when an action fails partway. Where a row cannot be put back, changes are stopped until a reset (PRD, FR-10).
- **The as-of date is an input to the install** (PRD, FR-1). On an install set to the Monday date, decisions are raised as issues the same way as on the default as-of date. A reset keeps the install's date (PRD, FR-34).
- **The reset removes everything an action added** (PRD, FR-34): purchase orders created, pack lists, chased marks, the settings, and the decision log, as well as the issues and what the product still holds for them. It does so by restoring the copy of the instance saved at the end of the install.
- **The sign-in** (PRD, FR-3). Every install has one. On the online demo it also has one button, which signs in with a shared account, so that button is a setting of the install. The MCP server and the canned request carry an account on every install. The roles the account needs are settled by the architecture (PRD, Open Question 10).
- **The MCP server's code** (PRD, section 6.1). The owner decided on 2026-11-30 that the MCP server is new code, built directly on the MCP SDK. The owner's existing MCP servers are not used and not changed, so the handoff's plan to build on the owner's own framework does not apply. The MCP server has no container: it runs on the person's own machine (PRD, FR-44). A model appears with it in the video only (PRD, section 6.3).
- **IRIS BI on the online demo.** Every visitor signs in with the same shared account. Opening IRIS BI dashboards there must not give a visitor the management pages or free queries (PRD, FR-38).
- **The weather forecast.** One call to the free weather source the handoff names, for the warehouse coordinates, returned the current humidity and 72 hourly values for three days ahead (checked on 2026-11-28).

Points from the Contest Planner's review of 2026-11-28:

- **The test reference for the day-by-day rules** (PRD, section 4.4). OcuDocket's rules are the Python of the data study's simulation, which worked every forward-looking figure in sections 1 to 4. Those figures are frozen here, and the rules must reproduce them. For the second dataset, the figures are compared with a saved copy that a person has reviewed once (PRD, FR-39).
- **A humid period has a minimum length** (PRD, FR-22, FR-26, Open Question 13). Task 3's issue must be raised once for a run of at least 12 hours, not once for each hour over the threshold.
- **Resets on the online demo** (PRD, FR-37, Open Question 12). The online demo resets by itself: 10 minutes after the last change, and no later than 30 minutes after the first. No rule depends on which visitor acted, so the online demo does not have to tell visitors apart. [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]
- **The install on Windows** (PRD, FR-32). Windows through WSL 2 is not tested, and the README says so. For a machine with no bash, the README gives `docker compose up -d` and the default address.
- **IRIS BI and the license** (PRD, FR-38, Open Question 9). The sign-in to Sam's screen takes none of the 8 license units, but an IRIS BI page opens a session of its own, which takes one. The 10-visitor measurement includes visitors who open a dashboard, and a visitor who cannot get one sees a page that says to try again in a minute.
- **The IPM package from build step 0** (PRD, FR-35, Open Question 8). The one-command install loads OcuDocket through the package manager from build step 0, so the package is right by construction. Its install test is in build step 0 too, and its publication is in the release procedure. On an instance that already holds data, the install loads only what is missing, and it stops with a plain message if the data is in another state or a reference figure differs. A package that does not install Sam's screen may not earn the bonus, which is why FR-35 requires the screen.
- **The check from outside the server** (PRD, FR-38). A scheduled job in the repository's own CI can make this check, with no new account and no new spend.
- **One mode of sign-in** (PRD, section 5). Every install signs in the same way, so the install the jury runs and the online demo are covered by the same tests.

Points from the UX work of 2026-11-28, and from the owner's answers of 2026-11-29:

- **The API contract** (PRD, FR-41). It gains a settled decision's content, and the time the decision list next starts fresh, or that nothing is due. By the owner's answer of 2026-11-29 it also names the other calls Sam's screen needs, which FR-41 lists.
- **The task checks' expected answers** (PRD, FR-48, Open Question 14). The README and the task checks take their expected answers from one place. No figure is recorded at an install or a reset.
- **Light and dark, and the typefaces** (PRD, section 5). Sam's screen follows the device's light or dark setting and keeps no choice of its own. The typefaces are bundled with Sam's screen and never loaded from a network, so every part still loads with no network.
- **Signing out** (PRD, FR-3, Open Question 15). Sam can sign out on every install. The sign-in takes none of the 8 concurrent users, so signing out has none to free.

Points from the Contest Planner's review of the UX documents, of 2026-11-29:

- **No reset while nothing has changed** (PRD, FR-37, FR-41). The online demo has no reset due until a change follows the last reset. The reset then comes 10 minutes after the last change, and no later than 30 minutes after the first. The API contract says when the decision list next starts fresh, or that nothing is due. [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]
- **The guide hidden** (PRD, FR-48). With the guide hidden, the task checks do not show, and no contest wording shows.

## 7. Notes for the UX work

Where a note restates a requirement, the requirement is named. The other notes are new here.

**The first thing Sam sees**

- The scenario's test is one person on a Monday morning with a tablet. The first part of Sam's screen must answer "what needs me today" without a scroll, with the guide on or hidden (FR-3).
- With build steps 0 to 2a only, nothing is due today. Sam's screen must say so plainly and lead to the two decisions under "this week" (FR-4).
- Every install opens on a sign-in. On the online demo it also has one button, "Enter the demo". The guide must not mention signing in, and the sign-in itself carries no guide (FR-3, FR-36, FR-47).

**A decision**

- A decision shows, in this order of importance: what is at risk, the deadline, the recommended option and its reason, the other options with their effects, and the assumption notes beside the numbers they affect.
- The product's decision call always takes about 5 seconds. Sam's screen must show progress and then show what changed, in numbers (FR-10). Each figure that the person's own action moved is marked for a short time, in color and in words (FR-11).
- The shipping rule decision recommends keeping 21 days. The lower options still need the clearest reasoning on Sam's screen: what each saves, and the shelf life it leaves stores (FR-13). The contest states the rule as a given, so relaxing it is the boldest choice OcuDocket offers.
- The order for Dark Chocolate Santas goes to Ribbon & Box Packaging, because the data says every supplier supplies every part. The assumption note must make that plain, or it will look like an error (FR-16).
- The decision to order short parts shows a short day that no order can prevent as a fact, apart from the options. For the supplied dataset that is Santas short by 212 on Monday, December 14, for one day. It must not read as a reason to hurry the order (FR-16).

**The as-of date and the reset**

- The as-of date is visible everywhere on Sam's screen (FR-1). It is set at install, and Sam's screen has no control that changes it.
- A decision stands once it is approved. The question before a large amount, on Approve and on Confirm, is the only guard against a wrong press, so it must be unmistakable (FR-9, FR-12).
- A change to the minimum days made in the settings asks nothing and has a decision log entry (FR-33).
- On the online demo, one line says when the decision list starts fresh: its time once a change has made a reset due, and until then that nothing is due. It is not a countdown, and nothing warns before a reset. A visitor who has Sam's screen open across a reset sees one message (FR-37).

**Words and sources**

- Words to keep: "decision", "job", "warning", "to do and watch". No internal identifiers on Sam's screen: no issue numbers, no part codes without the part's name, no class names (FR-3). The one exception is the full response in task check 2 (FR-48).
- The four task steps of the guide, the four ways into the tasks, and the titles of the task checks use the contest's own names for the tasks. Task check 3 keeps its title, "Task 3, humidity alerts: the storm warning" (PRD, FR-48).
- A date shows its year. The one exception is the deadline in a row of the decision list, which reads "Today, December 11" for the as-of date and as weekday, month, and day for any other date (PRD, section 5).
- Humidity figures carry their source and time. A clock time shows its date with its time, never a length of time counted from now (PRD, section 5). A figure from the recorded sample must not read as today's weather (FR-30).
- The storm warning says that its forecast is for outdoor air, and that the data has no reading from inside the warehouse (FR-22). Its line contains the word "humidity", so that a juror finds task 3 under the contest's name.

## 8. The data API test of 2026-11-28

The owner decided that every action changes data only through the product's documented data API. This test tried each change an action needs, and its reverse, which puts a row back when an action fails partway (PRD, FR-10).

How it was run: on a new container of the required image, made for the test and removed after it, with the supplied dataset's 17 files loaded. Every call went to the product's data API or its data model API, signed in as the superuser. After the test, the counts of purchase orders, purchase order lines, shipments, and lots were the same as before it.

| Action in the PRD | Change tried | Result of the change | Its reverse | Result of the reverse |
| --- | --- | --- | --- | --- |
| Order short parts (FR-16) | Create a purchase order, then its lines | Created | Delete the order | Deleted, and its lines with it |
| | Create an order with its lines in one call | Created, with both lines | Delete the order | Deleted, and its lines with it |
| Stop buying: cancel (FR-14) | Set a line's status to "Cancelled" | Changed | Set it back to "Active" | The line equals the original |
| | Delete a line | Deleted | Create it again with the same identifier | The line equals the original |
| Stop buying: defer (FR-14) | Change an order's requested ship and delivery dates | Changed | Change them back | The order equals the original |
| | Set a requested date on a line | Changed | Clear it | Cleared |
| Move suppliers (FR-17) | Change an order's supplier | Changed | Change it back | The order equals the original |
| | Move a line to another order | Moved | Move it back | Both orders equal the originals |
| Remove expired stock (FR-19) | Set a lot's quantity to 0 | Changed | Set it back | The lot equals the original |
| | Delete a lot | Deleted | Create it again with the same identifier | The lot equals the original |
| Chase shipments (FR-21, FR-15) | Write to a shipment's notes field | Changed | Clear it | The shipment equals the original |
| | Add a custom "chased time" attribute to shipments, set it, and filter by it | All three worked | Clear it | The shipment equals the original |
| The minimum days (FR-13, FR-33) | Create a custom object, then create and change a record of it | All three worked | Delete the record | Deleted |

What else the test showed, and what the architecture must do because of it:

- **Speed.** A single change took 5 to 9 milliseconds. Canceling 172 lines one call at a time took 1.1 seconds, and restoring them 1.0 second, with no failure.
- **No call changes several rows.** A change to an order with changes to its lines nested inside it was refused. Creating an order with its lines nested inside does work. So an action that changes many rows, such as canceling 172 purchase order lines, must put back the rows it has changed if a later call fails (PRD, FR-10).
- **The API checks no references.** It accepted an order for a supplier that does not exist and a line for a part that does not exist, on create and on change. It also deleted a line that a shipment line refers to. OcuDocket must make these checks itself (PRD, section 6.1).
- **An order's value is not recomputed** when one of its lines is deleted. OcuDocket must work values from the lines.
- **Sending a field with no value clears it,** which putting a row back needs when the field was empty before.
- **A record created again keeps its identifier and gets a new creation time.** Nothing in OcuDocket should depend on the creation time.
- **A custom attribute or object is permanent** on an instance once created, as the handoff says. Names must be right the first time.

What the test did not cover:

- How soon the product's cubes and KPIs reflect a change (PRD, Open Question 1).
- Calls made as an account other than the superuser (PRD, Open Question 10).
- Two writers changing the same row at once.
- The product's bulk upload call.

> [AMENDED 2026-12-08, owner answer U-134] Where this addendum's hand-worked figures differ from the engine's by one dollar (saves at 14 days: $31,660 here, $31,661 by the engine; at 0 days: $96,134 here, $96,135 by the engine), every public text (the README, the guide, the screen, the listing) quotes the engine's figure as the screen shows it. A judge never sees two figures for the same saving.
