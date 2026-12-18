/// The KPI gate: OcuDocket Kpi Gate, an adapterless service with no job of its own, which code outside the production uses to ask
/// the KPI reader item for raw values (OcuDocket.Product.KpiGate). It is enabled so that the director can make its service object.
Class OcuDocket.Ops.KpiGateItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Kpi Gate";

Parameter ItemClass = "OcuDocket.Product.KpiGate";

Parameter PoolSize = 0;

Parameter Enabled = 1;

}
