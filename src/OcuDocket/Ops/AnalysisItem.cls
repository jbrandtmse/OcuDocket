/// The analysis item: OcuDocket Analysis, one job, which the product's issue analysis sends each analysis to
/// (OcuDocket.Product.Analysis). It is declared disabled and the installer starts it after the package manager's transaction
/// has ended, so no update inside the transaction can start it.
Class OcuDocket.Ops.AnalysisItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "0";

Parameter ItemName = "OcuDocket Analysis";

Parameter ItemClass = "OcuDocket.Product.Analysis";

Parameter PoolSize = 1;

Parameter Enabled = 0;

}
