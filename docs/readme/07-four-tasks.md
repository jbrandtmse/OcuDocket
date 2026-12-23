## The four tasks

With the guide on, each contest task has a task check under "The four tasks" on the home view, and each task has its own page with the figures it checks:

- **Task 1, the on-time KPI.** Each supplier's on-time share comes from two raw KPIs of Supply Chain Orchestrator's KPI framework: its delivered shipments, and those delivered on time. OcuDocket works the share from the two counts, because Supply Chain Orchestrator's percentage KPI rounds its value up to a whole percent (reported as https://github.com/intersystems-community/sco-bug-reports/issues/23). Task check: "Supplier performance KPI", https://demo.ocudocket.com/ocudocket/#/supplier-kpi (local: http://localhost:52773/ocudocket/#/supplier-kpi). Page: [Task 1: the supplier performance KPI](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/51-on-time.md).
- **Task 2, the next-lot API.** `GET /ocudocket/api/v1/lots/next-expiring` answers with the lot of a part that expires next and can still ship. Task check: "Next-expiring lot API", https://demo.ocudocket.com/ocudocket/#/next-expiring-lot (local: http://localhost:52773/ocudocket/#/next-expiring-lot). Page: [Task 2: the next-expiring-lot API](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/52-lots.md).
- **Task 3, the humidity issue.** OcuDocket reads the weather forecast for the warehouse, and Supply Chain Orchestrator's own KPI raises one issue for each humid period: the storm warning (`GET /ocudocket/api/v1/humidity` gives each warning with the `issueUid` of its issue). It is a warning and not a decision: the data has no storage zones, no flag for goods that humidity harms and no reading from inside the warehouse, and OcuDocket invents none. So the warning offers no option. It states how much soft goods stock is exposed, <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.units -->16,823 units of Cookies and Candy worth <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.value -->$91,446.00 on the contest's data, and what to cover or ship first is Sam's call. Task check: "Humidity alerts", https://demo.ocudocket.com/ocudocket/#/humidity-alerts (local: http://localhost:52773/ocudocket/#/humidity-alerts). Page: [Task 3, humidity alerts: the storm warning](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/53-humidity.md).
- **Task 4, the warehouse dashboard.** The warehouse KPIs, each defined over a cube, are tiles under the decision list, and the IRIS BI dashboard "OcuDocket KPIs" charts the same cubes. The task check's page links the dashboard, on the online demo too. Task check: "Warehouse dashboard", https://demo.ocudocket.com/ocudocket/#/warehouse-dashboard (local: http://localhost:52773/ocudocket/#/warehouse-dashboard). Page: [Warehouse KPIs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/58-warehouse-kpis.md).

This command asks for Candy Canes (12 ct), part `PART001`:

<!-- ci-run: api-next-expiring -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/lots/next-expiring?part=PART001"
```

Asked in the same way for Gingerbread Cookies (10 ct), part `PART004`, the call shows the rule at work: it skips <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-1.skipped-expired -->1 expired lot and <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-1.skipped-too-soon -->4 lots that are too soon to ship, and answers with the lot of <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-1.units -->93 units that expires on January 4, 2027.

If `./install.sh` printed another port, use that port here and in the other commands of this README.
