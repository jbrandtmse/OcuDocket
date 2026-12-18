/// A test helper, not a test: the reconcile with its private read of the head object's rows (Records) open to a test. It is never
/// queued, started or saved. It has no step, so no list of loaded commands (Core.Subclasses) holds it, and its InstallOrder is 0,
/// so the install never sends it.
Class OcuDocket.Test.Flow.ReconcileRecordsProbe Extends OcuDocket.Flow.Reconcile
{

Parameter Step;

Parameter InstallOrder As INTEGER = 0;

/// The uids Records answers for the object, the kind and the condition (with the KPI name for closing), in its order, joined by
/// commas; the error text of the status when it refuses.
ClassMethod Uids(objectName As %String, kind As %String, which As %String, kpiName As %String = "") As %String
{
    Set sc = ..Records(objectName, kind, which, .records, kpiName)
    If $$$ISERR(sc) Quit $System.Status.GetErrorText(sc)
    Set uids = ""
    For position = 0:1:records.%Size() - 1 {
        Set uids = uids _ $Select(uids = "": "", 1: ",") _ records.%Get(position).uid
    }
    Quit uids
}

}
