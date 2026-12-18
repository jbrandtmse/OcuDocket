/// The product's own item Queue Issue Analysis, which starts the analysis of each issue that waits: it polls every second, not
/// every 30 seconds. The item keeps its own name and is not added, only given its setting (Shipped). The production's class is
/// not edited. The setting reaches the running production at the production update that follows the declarations
/// (OcuDocket.Ops.AfterInstall).
Class OcuDocket.Ops.QueueIssueAnalysisItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter Shipped As BOOLEAN = 1;

Parameter ItemName = "Queue Issue Analysis";

XData Settings [ MimeType = application/json ]
{
[{"target":"Adapter","name":"CallInterval","value":"1"}]
}

}
