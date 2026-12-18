## Superset

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

`./install.sh` also starts Apache Superset beside OcuDocket, connected to the Supply Chain Orchestrator data. It reads the data through a read-only SQL account that the install creates. The install pins a second host port for it (8088, or the next free one) and prints Superset's address, for example `http://localhost:8088/`; it opens on your computer only. To build Superset, the install also downloads its image from Docker Hub and one Python package from PyPI. The path with no bash starts OcuDocket without Superset.

Sign in to Superset with the account `admin`. Its password is `SUPERSET_ADMIN_PASSWORD` in the `.env` file in the repository's folder; the install generates it and never prints it.

The install also loads a report into Superset, the late supplier shipments report. It opens with no sign-in at `http://localhost:8088/superset/dashboard/late-shipments/` (use the port the install printed for Superset), and it is read-only: a visitor with no account cannot change a chart, a dataset or the connection, and cannot run SQL of their own. A shipment is late when it was delivered after its requested delivery date, or delivered with no requested delivery date: the rule behind OcuDocket's on-time share. The report ranks the suppliers with the most late shipments, at most ten of them, counts the late shipments by week of delivery, and lists them with each shipment's purchase order, requested delivery date, delivery date and days late. It supports one decision: which supplier to call about late deliveries. Pick a supplier in the Supplier filter to see only that supplier's late shipments in the weekly chart and the list.

To install without Superset, put the line `COMPOSE_PROFILES=` in `.env` before the first install.
