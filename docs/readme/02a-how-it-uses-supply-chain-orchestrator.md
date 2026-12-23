## How it uses Supply Chain Orchestrator

The rules and the screen are OcuDocket's own. The issues, their analysis, the workflow, the KPI framework and the data are Supply Chain Orchestrator's. Detection lives in the rules, not in the KPIs: the rules walk each part's supply against its need day by day through the horizon, which is a simulation, and an issue KPI is a count over a cube. So the rules write one record for each thing they find, and the issue KPI over a cube of those records raises one issue for each decision, not one for each data row. [How OcuDocket is built](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/architecture.md) has the diagram of a decision's life.

| What OcuDocket does | Supply Chain Orchestrator feature | Where in the code |
| --- | --- | --- |
| Records for the decisions, jobs and warnings that the rules find, and for the weather readings and the settings | Data model: five custom objects and one custom attribute, made through the data model API | [`CustomObjectDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/CustomObjectDeclaration.cls), [`DataModel.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataModel.cls) |
| One issue for each decision, job and warning | Issue management: nine issue KPIs (KPIs that generate issues), each over a cube of those records | [`IssueKpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/IssueKpiDeclaration.cls), [`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) |
| A decision's options and its recommended option | Issue analysis: a business process writes the root cause, an action scenario for each option and the recommendation | [`Analysis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Analysis.cls) |
| The wait for Sam, and Approve | Workflow: the process sends a workflow task, and Supply Chain Orchestrator's decision call (`completeissueworkflow`) resumes it with the option Sam chose | [`WorkflowItem.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/WorkflowItem.cls), [`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) |
| The change, row by row; if a row fails, the rows already changed are put back (with [one stated limit](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md#no-undo)) | Data API: one call for each record | [`Executor.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Executor.cls), [`DataApi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataApi.cls) |
| Task 1: the on-time share of each supplier | Analytics Cube and Business KPI: OcuDocket's own cube and two KPIs, defined and read through the KPI API | [`OnTime.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/OnTime.cls), [`OnTimeKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/OnTimeKpi.cls), [`Kpis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Kpis.cls) |
| Task 2: the next-expiring lot | SCO inventory data behind an IRIS REST API | [`Lots.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Api/Lots.cls) |
| Task 3: humidity readings in, an issue out | Data Integration, Business KPI and Issue Management: a business service of the production fetches the forecast, the readings are kept in a custom object, and an issue KPI raises one issue for each humid period | [`Weather.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Weather.cls), [`StormWarningKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/StormWarningKpi.cls) |
| Task 4: the warehouse KPIs and the dashboard | Analytics Cube, Business KPI and Dashboard: KPIs over OcuDocket's own cubes, shown as tiles and on an IRIS BI dashboard | [`KpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/KpiDeclaration.cls), [`Dashboards.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/Dashboards.cls) |
| Where it runs | Interoperability production: eight items added to Supply Chain Orchestrator's own production. One of them, a single job, applies the changes one at a time | [`Production.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Production.cls) |

OcuDocket does not use Supply Chain Orchestrator's Scenario Analysis. In its place, each option of a decision is an action scenario on the issue's analysis: OcuDocket's analysis process writes it there with its name and a sentence that carries the rules' figures, and marks one option as recommended. Approve resumes the workflow with the chosen option, applies it to the live data through the data API and logs it.

The online demo serves Sam's screen, OcuDocket's API, the IRIS BI dashboard "OcuDocket KPIs" (press "Dashboards" under "Other views") and a Superset report (once you have entered the demo, at `https://demo.ocudocket.com/superset/dashboard/late-shipments/`; the screen has no link to it). It does not serve Supply Chain Orchestrator's own pages or its data API, so these pictures are from a local install:

![Supply Chain Orchestrator's interoperability production with OcuDocket's items](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-production-items.png?raw=true)

<details>
<summary>Two more pictures: one decision as Supply Chain Orchestrator holds it, and one order line before and after an approval</summary>

![One decision as Supply Chain Orchestrator holds it: the issue, its options and the workflow task that waits for a choice](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-issue-options.png?raw=true)

![One purchase order line in Supply Chain Orchestrator's data before an approval and after it](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-order-line-before-after.png?raw=true)

</details>

<details>
<summary>See it in Supply Chain Orchestrator on a local install: the dashboard, the production and the issue</summary>

The addresses use port 52773; use the port that `./install.sh` printed.

- **The dashboard.** `http://localhost:52773/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=OcuDocket/OcuDocket%20KPIs.dashboard` is the IRIS BI dashboard. The account `sam` opens it. On the screen, "Dashboards" under "Other views" and the link on the task 4 page open it with no second sign-in.
- **The production.** `http://localhost:52773/csp/sc/EnsPortal.ProductionConfig.zen?PRODUCTION=SC.Core.BP.SCDefaultProduction` shows the production with OcuDocket's eight items. It needs an administrator account of your instance: `sam` holds one role, `OcuDocket_User`, and is refused there.
- **The issue.** A decision's page names its issue ("Supply Chain Orchestrator raised this decision as issue ..."), and `GET /ocudocket/api/v1/decisions/stop-buying__all` gives the same uid as `issueUid`. Supply Chain Orchestrator's own data API serves that issue, with its analysis and its scenarios, at `GET /api/SC/scdata/v1/issues/<issueUid>`, to an account that holds the data API's role. The account `sam` does not hold it.

</details>
