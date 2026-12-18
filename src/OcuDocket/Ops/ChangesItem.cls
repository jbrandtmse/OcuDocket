/// The change item: OcuDocket Changes, one job, runs each command in queue order (OcuDocket.Flow.Changes). It is declared
/// disabled and the installer starts it after the package manager's transaction has ended, so no update inside the transaction
/// can start it.
Class OcuDocket.Ops.ChangesItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Changes";

Parameter ItemClass = "OcuDocket.Flow.Changes";

Parameter PoolSize = 1;

Parameter Enabled = 0;

}
