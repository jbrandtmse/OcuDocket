/// Three steps of the product's own minute task (SC.Tasks.MasterTask) that tests run themselves, so that they do not wait for the
/// minute: Synch, the synchronization of the product's cubes (SC.Core.Tasks.SynchCube, the one that updates SupplyShipmentCube);
/// CheckAnalysis, the check that moves an analysis that waits to the status workflow (SC.Core.Tasks.CheckIssueAnalysisStatus); and
/// UpdateKpiIssues, the step that raises and closes the issues of the product's KPIs (SC.Core.Tasks.UpdateKPIIssue), which the race
/// run of DW-632 starts beside the reconcile. Only the Product layer and this package reach the product's classes (AD-1). Each
/// answers the task's own status and never raises. STACK ONLY, NEVER A DEVELOPMENT SLOT: the synchronization writes the product's
/// cubes and the KPI step raises and closes its issues.
Class OcuDocket.Test.Product.ProductTasks Extends %RegisteredObject
{

/// Runs the product's cube synchronization. The status is the task's, or the error of a task that raised.
ClassMethod Synch() As %Status
{
    Try {
        Set sc = ##class(SC.Core.Tasks.SynchCube).%New().OnTask()
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Runs the product's check of the status of the analyses. The status is the task's, or the error of a task that raised.
ClassMethod CheckAnalysis() As %Status
{
    Try {
        Set sc = ##class(SC.Core.Tasks.CheckIssueAnalysisStatus).%New().OnTask()
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Runs the product's step that raises and closes the issues of its KPIs, as its minute task does. The status is the
/// task's, or the error of a task that raised.
ClassMethod UpdateKpiIssues() As %Status
{
    Try {
        Set sc = ##class(SC.Core.Tasks.UpdateKPIIssue).%New().OnTask()
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

}
