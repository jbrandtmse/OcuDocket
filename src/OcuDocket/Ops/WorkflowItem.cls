/// The workflow item: OcuDocket Workflow, the product's standard workflow operation (EnsLib.Workflow.Operation) that holds the task
/// of each decision's issue. The analysis process (OcuDocket.Product.Analysis) sends one task to it for each decision and waits;
/// the product's call that takes a decision (OcuDocket.Product.Issues.Complete) answers the task with the option chosen. With
/// AutoCreateRole the item makes its own role, which has no users: the task stays unassigned, so no one answers it in the
/// Workflow Inbox (AD-8). The operation logs one ErrNoUsersFound for each task. The item does nothing until a task arrives, so it
/// is enabled with the production's update.
Class OcuDocket.Ops.WorkflowItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Workflow";

Parameter ItemClass = "EnsLib.Workflow.Operation";

Parameter PoolSize = 1;

Parameter Enabled = 1;

XData Settings [ MimeType = application/json ]
{
[{"target":"Host","name":"AutoCreateRole","value":"1"}]
}

}
