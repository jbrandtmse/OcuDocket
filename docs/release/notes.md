# Release notes

OcuDocket 1.0.2 is a Monday-morning decision list for Sam, the warehouse manager in the Holiday Rush scenario, built on InterSystems Supply Chain Orchestrator. These notes list the release by build step. A later step adds to the screen and leaves what an earlier step shows as it was.

## What changed in 1.0.2

- The decision list, the KPI tiles and a decision's page now fit a phone's screen.
- A decision's page and its entry in the decision log show the Supply Chain Orchestrator issue behind the decision.
- The charts of the IRIS BI dashboard "OcuDocket KPIs" are easier to read.
- Two labels in the online demo's header have plainer words, and the recorded storm warning says that it comes from a recorded sample.
- An instance installed from an earlier version is refused at its start by 1.0.2. To move to 1.0.2, install on a new volume (`docker compose down -v`, then `./install.sh`). `docker compose down -v` deletes the instance and all its data.

## What changed in 1.0.1

- 1.0.1 changes no feature and no screen. It moves the package version from 1.0.0 to 1.0.1, so that the Open Exchange listing and the package registry carry the README as it stands now.
- The README's bonus table has two new rows: IPM Package Deployment, which installs the package from the community package registry with `zpm "install ocudocket"`, and Online Demo, the demo at https://demo.ocudocket.com/, where "Enter the demo" signs you in with no account or password.
- An instance installed from 1.0.0 is refused at its start by 1.0.1. To move to 1.0.1, install on a new volume, as "Moving from an earlier version" below says.

## Step 0: the decision list, the install, the reset and the sign-in

- It installs with one command in Docker or with IPM.
- `./install.sh` starts OcuDocket, waits until it is healthy and prints the address. Sign in with the account `sam` and the password `ocudocket`.
- `./reset.sh` puts back the copy saved at the end of the install. It keeps the as-of date and clears everything done since.
- Every decision is logged with its effect before and after, and it stands until a reset.

## Step 1: the storm warning

- OcuDocket reads the forecast of the US National Weather Service for the warehouse, and the product's own KPI raises one issue for each humid period: the storm warning.
- Step 1 also loads a recorded sample of the same source, labeled "recorded" on the screen, and its storm warning is raised at install with no network call.

## Step 2a: the shipping rule, stop buying, pack first and remove expired stock

- The shipping rule decision shows the stock that rule holds back and what a lower minimum days would save.
- "Stop buying parts that are already covered" lists the purchase order lines for a covered part and shows how many of them can still be stopped.
- The pack-first list shows the lots to pack first this week. It is a list: it has no Confirm, it changes no stock and it writes no log entry.
- The job "Remove expired stock" appears on the strip while expired lots are in stock on hand, and one press of Confirm removes the lots in its total.

## Health view: data feed health

- "Data feed health" shows how the weather feed is doing, so that Sam can tell whether a humidity reading that looks out of date comes from a feed that is failing. It needs step 1.

## Step 3: short today, move suppliers, order short parts and chase overdue shipments

- "Short today" lists one decision for each part whose stock that can ship is less than the sales order lines due today need.
- "Move orders away from unreliable suppliers" appears when purchase order lines on order sit with a supplier that delivers late too often.
- "Order the parts that will run short" lists the parts that will run short against need through the horizon.
- The job "Chase overdue shipments" lists every supplier shipment that is overdue and not yet chased, so that Sam knows which suppliers to call.

## Soft goods: the storm warning's soft goods figure

- With the step `soft-goods` on, the storm warning also states how much soft goods stock a humid period puts at risk. It needs steps 1 and 2a.

## Back-test: the arrival estimates

- The back-test compares three arrival estimates with the actual delivery date over every delivered supplier shipment in the supplied dataset, as the mean absolute error in days.

## The second dataset

- The repository holds a second dataset in `data/second/`, made by OcuDocket's dataset generator. It installs by one setting, `OCUDOCKET_DATASET=second`, put in a file named `.env` before the install.

## The MCP server

- OcuDocket has an optional MCP server, so that an MCP client can read the decision list and approve a decision. It runs on your own machine, and neither the install nor the IPM package starts it.

## Moving from an earlier version

An instance that was installed from an earlier version of the package is refused at its start, with a message of this form: "This OcuDocket is version <the new version>, but the saved copy on this volume holds version <the saved version>. Install on a new volume (docker compose down -v, then ./install.sh); on a test stack, run ci/stack.sh reload." To move to this release, install on a new volume. `docker compose down -v` deletes the instance and all its data.
