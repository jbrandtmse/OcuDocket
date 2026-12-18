/// The chase overdue shipments job's issue KPI: the raw KPI OcuChaseOverdueShipments that raises the product's issue for the open
/// record of the job chase-overdue-shipments (one record, the subject all), over the head cube that only the reconcile builds. It is
/// not Epic 2's OcuOverdueShipments (OcuDocket.Ops.OverdueShipmentsKpi), the on-time measure of the overdue shipments. The head
/// object, the cube, the filter, the KPI name and the issue fields are OcuDocket.Ops.CandidateKpiDeclaration's rules; the issue's
/// texts are the keys chase-overdue-shipments.issue.* of OcuDocket.Text.ChaseOverdueShipments. As every job's issue (AD-19), it has an
/// analysis and no workflow task.
Class OcuDocket.Ops.ChaseOverdueShipmentsKpi Extends OcuDocket.Ops.CandidateKpiDeclaration
{

Parameter Step = "3";

Parameter KindId = "chase-overdue-shipments";

}
