## Tableau

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

OcuDocket also ships a Tableau Desktop workbook, `bi/tableau/OcuDocket.twb`, for a local install. The port and the account it uses are off by default. It was checked with Tableau Desktop 2026.3.

OcuDocket defines three read-only SQL views. `OcuDocket_BI_Tableau.Suppliers` holds each supplier's id and name. `OcuDocket_BI_Tableau.LateShipments` holds each late supplier shipment with its supplier, shipment, expected date, arrival date and days late. `OcuDocket_BI_Tableau.OrdersAtStake` holds each sales order that a late shipment holds up, with its supplier, sales order, customer and requested ship date. A shipment is late when it was delivered after its requested delivery date, the rule behind OcuDocket's on-time share; a delivered shipment with no requested delivery date also counts as late, with no expected date and no days late. The workbook's two tables read `LateShipments` and `OrdersAtStake`.

To turn Tableau on, put the line `OCUDOCKET_TABLEAU=1` in the `.env` file in the repository's folder before the first `./install.sh`. The install pins the port as `OCUDOCKET_TABLEAU_PORT` (1972, or the next free port) and opens it on your computer only (127.0.0.1). It also makes a read-only SQL account, `ocudocket_tableau`, that reads only the three views. The install generates the account's password as `OCUDOCKET_TABLEAU_PASSWORD` in `.env` and never prints it. At the end it prints the address to connect to, `jdbc:IRIS://127.0.0.1:<port>/SC`. The path with no bash, run on its own, publishes no port for Tableau and makes no account.

Tableau needs the InterSystems JDBC driver, `intersystems-jdbc-3.10.5.jar`, which ships inside OcuDocket's container. In the repository's folder, `docker compose cp iris:/usr/irissys/dev/java/lib/1.8/intersystems-jdbc-3.10.5.jar .` copies it out. Put it in Tableau's Drivers folder (on a Mac, `~/Library/Tableau/Drivers`; Tableau's help names the folder on Windows) before you start Tableau Desktop.

Open `bi/tableau/OcuDocket.twb` in Tableau Desktop. The workbook connects through "Other Databases (JDBC)" to `jdbc:IRIS://127.0.0.1:<port>/SC` with the dialect `genericjdbc`. It stores port 1972: if the install printed another port, edit the connection of each of its two data sources and change the port in its URL. Sign in as `ocudocket_tableau` with the password from `.env`. The workbook has two data sources, so Tableau may ask for the password twice.

The dashboard "Late shipments and the sales orders they hold up" opens on Golden Oven Bakery. It supports one decision: which supplier to call about late deliveries. Pick a supplier in the Supplier control: the tables "Late shipments" and "Sales orders at stake" show that supplier's late shipments (shipment, expected and arrival dates, days late) and the sales orders they hold up.
