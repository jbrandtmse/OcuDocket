/// The KPI reader: OcuDocket Kpi Reader, two jobs, which read the product's KPI values and reply (OcuDocket.Product.KpiReader).
/// It is declared disabled and the installer starts it after the package manager's transaction has ended, so no update inside the
/// transaction can start it.
Class OcuDocket.Ops.KpiReaderItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Kpi Reader";

Parameter ItemClass = "OcuDocket.Product.KpiReader";

Parameter PoolSize = 2;

Parameter Enabled = 0;

}
