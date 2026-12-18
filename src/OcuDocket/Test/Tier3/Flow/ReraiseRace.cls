/// The race measurement of DW-632 (Story 32.1), not a test and not run by any tier: new open decisions of the test kind
/// (OcuDocket.Test.Product.CandidateKpiFixture) are raised by the real reconcile while the product's own step that raises and
/// closes the issues of its KPIs (OcuDocket.Test.Product.ProductTasks.UpdateKpiIssues) runs within a quarter of a second of it,
/// round after round, and the class counts what the reconcile did with each closed issue. Run(rounds, perRound) is called in an
/// IRIS session of a throwaway stack (ci/stack.sh session --name N SC). In each round it writes perRound open records (uids
/// zz-test-decision__zz-r<round>-<n>), sends the real reconcile through the gate while a job runs the product's step after a
/// random delay of 0 to 250 ms, then sends reconciles (and the product's status check, so that no wait is for the minute) until
/// each record is listed or failed, for at most 150 seconds; then it counts, ends each record's analysis the way the plan tests'
/// teardown does (DecisionPlanCase.EndAnalysis with reopen 1), and clears the records. It prints one line,
/// records= closes_met= reraised= failed_product= two_open_issues= uncompleted_left= stuck= task_errors= send_errors=, where a
/// close met is a record whose issue the product closed as no longer valid while the record was open (seen by the poll or by any
/// warning of the recovery: the three share their first words), reraised those the reconcile raised again (one warning of the
/// raise kind), failed_product the records failed with the cause product, two_open_issues the records with more than one issue
/// that is not closed, uncompleted_left the analyses of a record's issue left uncompleted beyond the one an open record's issue
/// waits on, read before the harness ends anything, and again after it ended each record's analysis, stuck the records still
/// open and not listed at the round's cap, task_errors the rounds whose product step did not end or answered an error, and
/// send_errors the reconciles the gate did not take. The pass line is all of those 0 and every close met raised again; a run with
/// closes_met 0 also prints that it met no close, so its line says nothing of the re-raise. STACK ONLY, NEVER A DEVELOPMENT SLOT:
/// it pauses the reconciler, creates and closes issues and analyses, and writes records of the data API (the fixture takes them
/// away).
Class OcuDocket.Test.Tier3.Flow.ReraiseRace Extends %RegisteredObject
{

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The seconds a round waits at most for its records to be listed or failed.
Parameter RoundCap = 150;

/// The node the product's job answers through.
Parameter Node = "^IRIS.Temp.OcuDocketReraiseRace";

/// The names of the totals the rounds add to.
Parameter Totals = "records,met,reraised,failed,two,left,stuck,task,sends";

/// Runs the rounds and prints the line. The status is the first error that stopped the run, else an error that names the pass line
/// when failed_product, two_open_issues, uncompleted_left, stuck, task_errors or send_errors is above 0 or reraised is below
/// closes_met (the line is printed first); the fixture is unloaded and the reconciler resumed whatever happens.
ClassMethod Run(rounds As %Integer = 6, perRound As %Integer = 10) As %Status
{
    Set fixture = ..#Fixture, sc = $$$OK
    Kill totals
    For place = 1:1:$Length(..#Totals, ",") {
        Set totals($Piece(..#Totals, ",", place)) = 0
    }
    Set sc = $ClassMethod(fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Try {
        Set sc = $ClassMethod(fixture, "Reset")
        For round = 1:1:rounds {
            If $$$ISERR(sc) Quit
            Set sc = ..Round(round, perRound, .totals)
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Do $ClassMethod(fixture, "Unload")
    Write !, "records=", totals("records"), " closes_met=", totals("met"), " reraised=", totals("reraised"), " failed_product=", totals("failed"), " two_open_issues=", totals("two"), " uncompleted_left=", totals("left"), " stuck=", totals("stuck"), " task_errors=", totals("task"), " send_errors=", totals("sends")
    If totals("met") = 0 Write !, "no close was met: the line says nothing of the re-raise"
    If $$$ISERR(sc) Write !, "error=", $System.Status.GetErrorText(sc)
    If $$$ISOK(sc) && ((totals("failed") > 0) || (totals("two") > 0) || (totals("left") > 0) || (totals("stuck") > 0) || (totals("task") > 0) || (totals("sends") > 0) || (totals("reraised") < totals("met"))) {
        Set sc = $$$ERROR($$$GeneralError, "The race missed its pass line: failed_product " _ totals("failed") _ ", two_open_issues " _ totals("two") _ ", uncompleted_left " _ totals("left") _ ", stuck " _ totals("stuck") _ ", task_errors " _ totals("task") _ ", send_errors " _ totals("sends") _ ", reraised " _ totals("reraised") _ " of closes_met " _ totals("met") _ ".")
    }
    Quit sc
}

/// One round: the records, the reconcile with the product's step beside it, the wait, the count, the end of the analyses and the
/// clearing. The totals are added to.
ClassMethod Round(round As %Integer, perRound As %Integer, ByRef totals) As %Status
{
    Set fixture = ..#Fixture, kind = $Parameter(fixture, "Kind"), sc = $$$OK
    For place = 1:1:$Length(..#Totals, ",") {
        If '$Data(totals($Piece(..#Totals, ",", place))) Set totals($Piece(..#Totals, ",", place)) = 0
    }
    For n = 1:1:perRound {
        Set uids(n) = kind _ "__zz-r" _ round _ "-" _ n
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Record", uids(n))
    }
    If $$$ISERR(sc) Quit sc
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set node = ..#Node
    Kill @node
    Job ##class(OcuDocket.Test.Tier3.Flow.ReraiseRace).TaskJob($Random(251), node)
    Set sent = ##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
    If $$$ISERR(sent) Set totals("sends") = totals("sends") + 1
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Kill met
    For {
        Set open = 0
        For n = 1:1:perRound {
            Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uids(n))
            Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uids(n))
            If (row.state = "open") && (issue '= "") && ##class(OcuDocket.Product.Issues).ClosedByProduct(issue) Set met(uids(n)) = 1
            If (row.state = "open") && ((row.listedAt = "") || (row.listedAt = $Char(0))) Set open = open + 1
        }
        If (open = 0) || ((##class(OcuDocket.Core.Clock).Ticks() - began) >= ..#RoundCap) Quit
        Do ##class(OcuDocket.Test.Product.ProductTasks).CheckAnalysis()
        Hang 2
        Set sent = ##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
        If $$$ISERR(sent) Set totals("sends") = totals("sends") + 1
    }
    Set totals("stuck") = totals("stuck") + open
    If '##class(OcuDocket.Test.Tier3.Flow.ReraiseRace).Finished(node) || ($Get(@node@("status")) '= "ok") Set totals("task") = totals("task") + 1
    For n = 1:1:perRound {
        Set uid = uids(n), issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid)
        Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
        Set totals("records") = totals("records") + 1
        Set warned = ##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "of the open record " _ uid _ " as no longer valid, with no press")
        Set raised = ##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "of the open record " _ uid _ " as no longer valid, with no press. The reconcile raised it again")
        If warned Set met(uid) = 1
        If $Data(met(uid)) Set totals("met") = totals("met") + 1
        If raised Set totals("reraised") = totals("reraised") + 1
        If (row.state = "failed") && (row.cause = "product") Set totals("failed") = totals("failed") + 1
        If ..NotClosedIssues(uid) > 1 Set totals("two") = totals("two") + 1
        If issue '= "" {
            Set count = ##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue)
            Set left = $Select(count < 0: 1, 1: count - (row.state = "open"))
            Set totals("left") = totals("left") + $Select(left < 0: 0, 1: left)
            Do ##class(OcuDocket.Test.Flow.DecisionPlanCase).EndAnalysis(issue, 1)
            Set left = ##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue)
            Set totals("left") = totals("left") + $Select(left < 0: 1, 1: left)
        }
    }
    Quit $ClassMethod(fixture, "Reset")
}

/// The job that runs the product's step that raises and closes the issues of its KPIs, after the delay in milliseconds, and says
/// it is done through the node.
ClassMethod TaskJob(delay As %Integer, node As %String)
{
    Hang delay / 1000
    Set sc = ##class(OcuDocket.Test.Product.ProductTasks).UpdateKpiIssues()
    Set @node@("status") = $Select($$$ISOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
    Set @node@("done") = 1
}

/// Waits at most 60 seconds for the product's job to be done.
ClassMethod Finished(node As %String) As %Boolean
{
    Quit ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 60)
}

/// The number of issues of the test KPI for the record that are not closed.
ClassMethod NotClosedIssues(uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectType = ? AND impactedObjectId = ? AND status <> ?", $Parameter(..#Fixture, "KpiName"), $Parameter(..#Fixture, "Object"), uid, ##class(OcuDocket.Product.Issues).#Closed)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

}
