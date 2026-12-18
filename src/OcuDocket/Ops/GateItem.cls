/// The gate: OcuDocket Gate, an adapterless service with no job of its own, which code outside the production uses to send a
/// command to the change item (OcuDocket.Flow.Gate). It is enabled so that the director can make its service object.
Class OcuDocket.Ops.GateItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Gate";

Parameter ItemClass = "OcuDocket.Flow.Gate";

Parameter PoolSize = 0;

Parameter Enabled = 1;

}
