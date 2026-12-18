/// The reconciler item: OcuDocket Reconciler, the 5-second timer that queues the reconcile command while an open record has no
/// listedAt (OcuDocket.Flow.Reconciler). It is declared disabled, and the installer starts it (OcuDocket.Ops.AfterInstall).
Class OcuDocket.Ops.ReconcilerItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Reconciler";

Parameter ItemClass = "OcuDocket.Flow.Reconciler";

Parameter PoolSize = 1;

Parameter Enabled = 0;

XData Settings [ MimeType = application/json ]
{
[{"target":"Adapter","name":"CallInterval","value":"5"}]
}

}
