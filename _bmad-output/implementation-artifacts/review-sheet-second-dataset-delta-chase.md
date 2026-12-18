# Review sheet, delta: expected figures of the generated data for the owners added after the main sheet

This sheet adds the owners that are not on `review-sheet-second-dataset.md`: `chase-overdue-shipments`. Its files are those of `expected/second/2026-12-11/` that the main sheet does not cover (1 file, 7 figures), written by `cd python && python3.12 -B -m tests.second_expected files` from the rules core over `data/second` (seed 1) at the default settings. This sheet is built from them by `... second_expected sheet delta`; regenerate it with that command and never edit it. It holds no review record: the lead records the owner's answer in the story spec.

Check every figure with one command. It works each figure again with the rules core over `data/second` (Python only, no instance), prints it with that value beside the value in the expected file and a mark, and exits with 0 only when all of them match:

    cd python && python3.12 -B -m tests.second_expected compare

That one command lists every figure of the folder, the main sheet's and this sheet's (11 files, 205 figures in all), so you need no second command for these.

Below, the one rule group says in one line what the rule computes and how many of the figures it makes, then shows 2 or 3 spot figures. For each spot you get where you see the same number after installing with `OCUDOCKET_DATASET=second` (the screen place and the REST call with its field), and the rows of `data/second/` that produce it, so that you can check it by hand from the CSV files. A figure marked install output only has no screen: it is the line the install prints for it. A key list that is cut shows its first keys and counts the rest.

The figures are worked for the as-of date 2026-12-11, the horizon 2027-01-31 and the default minimum days 21. Where a figure is 0 or empty, its rows show from the CSV files, with the job's own rule, why nothing is listed.

## 1. Chase overdue shipments

Rule: The supplier shipments with no delivery date that have been on the way, from the ship date to the as-of date, at least as long as the longest delivery on record and are not chased (the CSV files carry no chased mark), with those that carry a short part or a part short today listed first (jobs.chase_overdue_shipments, deliveries.overdue_shipments).

Figures in the group: 7.

- `chase-overdue-shipments/listed.shipments` = 0
  - You see it: Jobs strip: no job "Chase overdue shipments", because the job is listed only while an overdue shipment is not chased. REST: GET /v1/strip, jobs[] holds no item of kind chase-overdue-shipments. The KPI tile "Overdue shipments" counts the overdue shipments by the same days rule, without the chased mark. REST: GET /v1/kpis, the item named "Overdue shipments", field figure.value.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 1 in all): the delivered supplier shipments with the most days from ShipDate to DeliveryDate: that is the longest delivery, 12 days, and a shipment is overdue once it has been on the way that many days. Keys: `898849e3-ac20-4da3-d322-2cf29c012483`.
  - Rows of `data/second/supplyShipments.csv` (column `ID`, 20 in all): every supplier shipment with no DeliveryDate (20): the most days any of them has been on the way at the as-of date (the as-of date less ShipDate) is 9, and 0 of them reach the longest delivery; the CSV files carry no chased mark. Keys: `d80e4814-beec-2425-c5e3-992305cd94b2`, `acc06813-87e5-3831-735b-6eb4dd8fe096`, `3c5a90b7-afd5-c452-2ee1-cb42f51c2c50`, and 17 more.
- `chase-overdue-shipments/listed.units` = 0
  - You see it: The same job: its figures line, which carries the units of the listed shipments. REST: GET /v1/strip, jobs[] of that kind, field figures. Both show only while the job is listed: with no job listed (the spot above) there is no figures line, and the 0 shows in the figure's CHECK line of the install output.
  - Rows of `data/second/supplyShipmentLines.csv` (column `ID`, 29 in all): the lines of the shipments on the way (a ShipmentId whose shipment has no DeliveryDate): 29 lines in all, of which 0 are on an overdue shipment, and the units are the Quantity of those. Keys: `d80e4814-beec-2425-c5e3-992305cd94b2-10`, `d80e4814-beec-2425-c5e3-992305cd94b2-20`, `acc06813-87e5-3831-735b-6eb4dd8fe096-10`, and 26 more.
- `chase-overdue-shipments/first.shipments` = 0
  - You see it: The same job: the shipments that carry a short part or a part short today come first in its rows. REST: GET /v1/strip/{uid}/rows, rows[] of that job. Both show only while the job is listed: with no job listed (the first spot) there are no rows, and the 0 shows in the figure's CHECK line of the install output.
  - Rows of `data/second/products.csv` (column `ID`, 2 in all): the parts that are short or short today at the minimum days, the job's own rule (a flagged shipment carries one of them). Keys: `PART009`, `PART011`.
  - Rows of `data/second/supplyShipmentLines.csv` (column `ID`, 0 in all): the lines of those parts on the shipments on the way (0), which give the flagged shipments among the overdue ones. Keys: none.
