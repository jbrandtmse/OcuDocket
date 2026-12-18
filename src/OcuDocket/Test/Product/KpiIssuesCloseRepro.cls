/// The reproduction of DW-632 for the owner's bug report (never filed by us): the product closes the issue of a record that its KPI
/// still counts, with no press, when two kpiissues calls for the KPI meet, and the close leaves the issue's analysis, its workflow
/// task and its process waiting. Not a test, and no tier runs it. Run it on a throwaway stack (never a development slot), in an
/// IRIS session of the namespace SC:
///
///     ci/stack.sh session --name N SC
///     Do ##class(OcuDocket.Test.Product.KpiIssuesCloseRepro).Forced()
///     Do ##class(OcuDocket.Test.Product.KpiIssuesCloseRepro).Race(100, 180)
///
/// The product's calls are the documented ones: the KPI framework's kpiissues, runissueanalysis and closeissue (scbi/v1), and
/// the data API (scdata/v1) for the records. The issues and analyses are read from the product's tables by SQL. No product source and no product class is called (the clean-up at the end uses OcuDocket's own Issues.EndLeft, which
/// writes the status workflow back through the data API and calls closeissue). The test kind zz-test-decision, its KPI and its records come from
/// OcuDocket.Test.Product.CandidateKpiFixture, which pauses the reconciler of this product while the run lasts, so that the only
/// callers of kpiissues are this class and the product's own minute task.
///
/// Forced(): one open record of the test kind with an issue whose analysis waits on its workflow task; the record is left out of
/// its KPI's cube (its state is settled in the data API and the cube is built again) for one kpiissues call, and is open again
/// after it. It prints the issue's status and resolution type, that its analysis still waits, and what closeissue and
/// runissueanalysis answer for the closed issue and whether anything changed. The answers of the run on 2026-12-13 are in the
/// spec of Story 32.1: the issue reads closed with the resolution noLongerValid, its analysis 1 still reads workflow with its
/// task, runissueanalysis is refused, and a new issue for the record is not raised while the closed issue exists.
///
/// Race(records, seconds): records open records of the test kind are counted by the KPI; for seconds seconds two kpiissues calls
/// for the KPI are started together and repeated; then kpiissues is called in a loop across 3 minute boundaries, beside the
/// product's own minute task. It prints how many issues of the counted (open) records read closed with the resolution
/// noLongerValid, once after the paired calls (paired_no_longer_valid=) and once at the end (records=, issues=,
/// no_longer_valid=), so the closes of the paired calls and those of the loop beside the minute task are told apart. A count of
/// 0 is a result: the race is not met every time.
///
/// Link to DW-481 (inference only): a listed record failed, its issue closed, and the product's own close was seen twice; this
/// class does not measure that link.
Class OcuDocket.Test.Product.KpiIssuesCloseRepro Extends %RegisteredObject
{

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The seconds Forced waits at most for the analysis to wait on its workflow task (the product's minute task moves it there).
Parameter WaitFor = 240;

/// The node the second caller of the race answers through.
Parameter Node = "^IRIS.Temp.OcuDocketKpiRepro";

/// The one open record of the test kind and its issue, an analysis that waits, then the close and what the calls answer.
ClassMethod Forced()
{
    Set fixture = ..#Fixture, uid = $Parameter(fixture, "Kind") _ "__zz-repro", kpi = $Parameter(fixture, "KpiName")
    Set sc = $ClassMethod(fixture, "Load")
    If $$$ISERR(sc) {
        Write !, "load failed: ", $System.Status.GetErrorText(sc)
        Quit
    }
    Try {
        Do $ClassMethod(fixture, "Reset")
        Set sc = $ClassMethod(fixture, "Record", uid)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Issues).Raise(kpi)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Issues).IssueOf(kpi, $Parameter(fixture, "Object"), uid, .issue, .analyzed)
        If $$$ISOK(sc) && (issue = "") Set sc = $$$ERROR($$$GeneralError, "kpiissues raised no issue for the record.")
        If $$$ISOK(sc) && 'analyzed Set sc = ##class(OcuDocket.Product.Issues).Analyze(issue)
        If $$$ISERR(sc) {
            Write !, "setup failed: ", $System.Status.GetErrorText(sc)
        } Else {
            Write !, "issue ", issue, " raised for the open record ", uid
            Set waits = ..AwaitWaiting(issue)
            Write !, "analysis waits on its workflow task: ", waits
            Set path = ##class(OcuDocket.Product.DataApi).PathOf($Parameter(fixture, "Object"))
            Do ##class(OcuDocket.Product.DataApi).Update(path, uid, {"state":"settled"})
            Do ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
            Set sc = ##class(OcuDocket.Product.Issues).Raise(kpi)
            Write !, "kpiissues with the record left out of the cube: ", ..Text(sc)
            Do ##class(OcuDocket.Product.DataApi).Update(path, uid, {"state":"open"})
            Write !, "after the close: ", ..Facts(issue)
            Set closeSC = ##class(OcuDocket.Product.Issues).CloseOne(issue)
            Write !, "closeissue on it: ", ..Text(closeSC), "; ", ..Facts(issue)
            Set runSC = ##class(OcuDocket.Product.Issues).Analyze(issue)
            Hang 5
            Write !, "runissueanalysis on it: ", ..Text(runSC), "; ", ..Facts(issue)
            Do ##class(OcuDocket.Product.Issues).Raise(kpi)
            Write !, "kpiissues again with the record counted: issues for the record ", ..IssueCount(kpi, uid)
        }
    } Catch exception {
        Write !, "error: ", $System.Status.GetErrorText(exception.AsStatus())
    }
    Do ..Clean(kpi)
    Do $ClassMethod(fixture, "Unload")
    Write !, "done"
}

/// The race: records open records, two kpiissues calls started together and repeated for seconds seconds, then kpiissues in a loop
/// across 3 minute boundaries.
ClassMethod Race(records As %Integer = 100, seconds As %Integer = 180)
{
    Set fixture = ..#Fixture, kind = $Parameter(fixture, "Kind"), kpi = $Parameter(fixture, "KpiName")
    Set sc = $ClassMethod(fixture, "Load")
    If $$$ISERR(sc) {
        Write !, "load failed: ", $System.Status.GetErrorText(sc)
        Quit
    }
    Try {
        Do $ClassMethod(fixture, "Reset")
        For n = 1:1:records {
            Set sc = $ClassMethod(fixture, "Record", kind _ "__zz-repro-" _ n)
            If $$$ISERR(sc) Quit
        }
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
        If $$$ISERR(sc) {
            Write !, "setup failed: ", $System.Status.GetErrorText(sc)
        } Else {
            Set began = ##class(OcuDocket.Core.Clock).Ticks(), pairs = 0
            While (##class(OcuDocket.Core.Clock).Ticks() - began) < seconds {
                Set node = ..#Node
                Kill @node
                Job ##class(OcuDocket.Test.Product.KpiIssuesCloseRepro).Second(kpi, node)
                Do ##class(OcuDocket.Product.Issues).Raise(kpi)
                Do ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 60)
                Set pairs = pairs + 1
            }
            Write !, "two kpiissues calls together: ", pairs, " pairs in ", seconds, " seconds"
            Write !, "paired_no_longer_valid=", ..Count("SELECT COUNT(*) FROM SC_Data.Issue WHERE triggerObjectId = ? AND status = 'closed' AND resolutionType = 'noLongerValid'", kpi)
            Set boundaries = 0, minute = $Extract(##class(OcuDocket.Core.Clock).Now(), 1, 16)
            While boundaries < 3 {
                Do ##class(OcuDocket.Product.Issues).Raise(kpi)
                Hang 1
                Set now = $Extract(##class(OcuDocket.Core.Clock).Now(), 1, 16)
                If now '= minute Set boundaries = boundaries + 1, minute = now
            }
            Write !, "kpiissues across 3 minute boundaries: done"
            Write !, "records=", ..Count("SELECT COUNT(DISTINCT impactedObjectId) FROM SC_Data.Issue WHERE triggerObjectId = ?", kpi), " issues=", ..Count("SELECT COUNT(*) FROM SC_Data.Issue WHERE triggerObjectId = ?", kpi), " no_longer_valid=", ..Count("SELECT COUNT(*) FROM SC_Data.Issue WHERE triggerObjectId = ? AND status = 'closed' AND resolutionType = 'noLongerValid'", kpi)
        }
    } Catch exception {
        Write !, "error: ", $System.Status.GetErrorText(exception.AsStatus())
    }
    Do ..Clean(kpi)
    Do $ClassMethod(fixture, "Unload")
    Write !, "done"
}

/// The second caller of kpiissues in a pair, started with the first.
ClassMethod Second(kpi As %String, node As %String)
{
    Set sc = ##class(OcuDocket.Product.Issues).Raise(kpi)
    Set @node@("done") = 1
}

/// Waits at most WaitFor seconds, until the issue's status is workflow and its latest analysis waits (the status workflow), the
/// product's own minute task moving it there. 1 when it waits.
ClassMethod AwaitWaiting(issue As %String) As %Boolean
{
    Set waits = 0
    For second = 1:1:..#WaitFor {
        Set waits = ##class(OcuDocket.Product.Issues).WaitsOnWorkflow(issue)
        If waits Quit
        Hang 1
    }
    Quit waits
}

/// The issue's status, its resolution type, its number of analyses and the status of the latest one, as a sentence.
ClassMethod Facts(issue As %String) As %String
{
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issue)
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 status FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId = (SELECT %ID FROM SC_Data.Issue WHERE uid = ?) ORDER BY runSequence DESC", issue)
    Set analysis = $Select(result.%SQLCODE < 0: "unreadable", result.%Next(): result.%GetData(1), 1: "none")
    Quit "the issue reads " _ row.status _ ", resolution " _ $Select(row.resolutionType = "": "none", 1: row.resolutionType) _ "; " _ ##class(OcuDocket.Product.Issues).Analyses(issue) _ " analysis(es), the latest reads " _ analysis
}

/// The number of issues of the KPI for the record.
ClassMethod IssueCount(kpi As %String, uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectId = ?", kpi, uid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.%GetData(1)
}

/// The first column of the one row of the constant statement, with the KPI as its one parameter.
ClassMethod Count(sql As %String, kpi As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, sql, kpi)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.%GetData(1)
}

/// OK, or the error text of the status as the product's client gives it.
ClassMethod Text(status As %Status) As %String
{
    Quit $Select($$$ISOK(status): "OK", 1: $System.Status.GetErrorText(status))
}

/// Ends what the run left waiting on its task (Issues.EndLeft: the status workflow is written back through the data API and
/// closeissue is called, which ends the analysis, its task and its process); the fixture's Unload then takes the records and the
/// issues away.
ClassMethod Clean(kpi As %String)
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ?", kpi)
    Set count = 0
    While result.%Next() {
        Set count = count + 1, issues(count) = result.%Get("uid")
    }
    For place = 1:1:count {
        Do ##class(OcuDocket.Product.Issues).EndLeft(issues(place))
    }
}

}
