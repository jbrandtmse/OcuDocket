## How it uses Supply Chain Orchestrator

The rules and the screen are OcuDocket's own. The issues, their analysis, the workflow, the KPI framework and the data are Supply Chain Orchestrator's. [How OcuDocket is built](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/architecture.md) has the diagram of a decision's life.

| What OcuDocket does | Supply Chain Orchestrator feature | Where in the code |
| --- | --- | --- |
| Records for the decisions, jobs and warnings that the rules find, and for the weather readings and the settings | Data model: five custom objects and one custom attribute, made through the data model API | [`CustomObjectDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/CustomObjectDeclaration.cls), [`DataModel.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataModel.cls) |
| One issue for each decision, job and warning | Issue management: nine issue KPIs (KPIs that generate issues), each over a cube of those records | [`IssueKpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/IssueKpiDeclaration.cls), [`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) |
| A decision's options and its recommended option | Issue analysis: a business process writes the root cause, an action scenario for each option and the recommendation | [`Analysis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Analysis.cls) |
| The wait for Sam, and Approve | Workflow: the process sends a workflow task, and the product's decision call (`completeissueworkflow`) resumes it with the option Sam chose | [`WorkflowItem.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/WorkflowItem.cls), [`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) |
| The change, row by row; if a row fails, the rows already changed are put back (one limit is stated under "No Undo") | Data API: one call for each record | [`Executor.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Executor.cls), [`DataApi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataApi.cls) |
| Task 1: the on-time share of each supplier | Analytics Cube and Business KPI: OcuDocket's own cube and two KPIs, defined and read through the KPI API | [`OnTime.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/OnTime.cls), [`OnTimeKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/OnTimeKpi.cls), [`Kpis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Kpis.cls) |
| Task 2: the next-expiring lot | SCO inventory data behind an IRIS REST API | [`Lots.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Api/Lots.cls) |
| Task 3: humidity readings in, an issue out | Data Integration, Business KPI and Issue Management: a business service of the production fetches the forecast, the readings are kept in a custom object, and an issue KPI raises one issue for each humid period | [`Weather.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Weather.cls), [`StormWarningKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/StormWarningKpi.cls) |
| Task 4: the warehouse KPIs and the dashboard | Analytics Cube, Business KPI and Dashboard: KPIs over OcuDocket's own cubes, shown as tiles and on an IRIS BI dashboard | [`KpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/KpiDeclaration.cls), [`Dashboards.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/Dashboards.cls) |
| Where it runs | Interoperability production: eight items added to the product's own production. One of them, a single job, applies the changes one at a time | [`Production.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Production.cls) |

The online demo does not serve the product's own pages, so these pictures are from a local install:

![One decision as Supply Chain Orchestrator holds it: the issue, its options and the workflow task that waits for a choice](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-issue-options.png?raw=true)

![The product's interoperability production with OcuDocket's items](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-production-items.png?raw=true)

![One purchase order line in the product's data before an approval and after it](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-order-line-before-after.png?raw=true)
