/// The product's issue calls (scbi/v1), through Client, and the reads of the product's issue tables: the one place that raises an
/// issue from a KPI, starts an issue's analysis, takes a decision through completeissueworkflow, closes an issue and asks about an
/// issue's status and its analysis. The reconcile (OcuDocket.Flow.Reconcile) is the only production caller of Raise, Analyze,
/// Close, EndLeft, Reraise and SetStatus (the one write of an issue's status through the data API, AD-7), and the decisions area
/// (OcuDocket.Api.Decisions*) the only production caller of Complete; tests reach the same writes only through these methods
/// (ci/tests/issue-calls.test.sh). Every read of an issue table that the
/// reconcile and its timer make is here, except the condition closing of Reconcile.Records, whose constant statements read the
/// issue table themselves (the analysis item reads its issue in OcuDocket.Product.Analysis). A read of the issue or
/// analysis table that fails (SQLCODE below 0, when the statement runs or when its row is fetched) raises its error: StatusOf, Held,
/// Latest and what builds on them (Spent, Settled, AnalysisReady, AnalysisStarted, WaitsOnWorkflow) never answer "none" for a table they cannot read,
/// and IssueOf returns the error. A uid the table does not hold is answered empty, with no error. Complete cuts a comment at CommentLength characters and, when
/// the product answers it with an error, reads the issue's status again: a choice that reads taken (Taken) is no error.
Class OcuDocket.Product.Issues Extends %RegisteredObject
{

/// The KPI framework's path below the product's API root.
Parameter Root = "scbi/v1/";

/// The product's table of issues.
Parameter IssueTable = "SC_Data.Issue";

/// The product's table of issue analyses.
Parameter AnalysisTable = "SC_Core_Data_Internal.IssueAnalysis";

/// The status of an analysis that has ended.
Parameter Ended = "completed";

/// The statuses of an analysis that ended without a result: the issue it belongs to will never be listed.
Parameter EndedBad = "failed,terminated";

/// The status of an analysis that waits on its workflow task. closeissue closes the issue of such an analysis, and cleans the
/// analysis, the task and the waiting process (E-46).
Parameter Waiting = "workflow";

/// The status of an issue that is open: no workflow has started on it.
Parameter Open = "open";

/// The status of an issue whose workflow task waits, while its analysis has the status Waiting.
Parameter InWorkflow = "workflow";

/// The status the product gives an issue once a choice was made through completeissueworkflow, until the process that waited
/// for the choice reports its result (OcuDocket.Product.Analysis): then it is closed, or in the status ActionError.
Parameter Triggered = "workflow action triggered";

/// The status of a closed issue. A closed issue is not open again, except through Reraise.
Parameter Closed = "closed";

/// The resolution type of an issue the product closed itself because its KPI no longer counted the record. closeissue gives the
/// resolution manual and a decision's report gives bpl.
Parameter NoLongerValid = "noLongerValid";

/// The path of the issues in the data API (the one write of an issue's status goes through it: SetStatus).
Parameter DataPath = "issues";

/// The seconds EndLeft reads the analyses left uncompleted at most, a tenth of a second apart, until the close has ended one (a
/// withdrawal of a waiting issue takes about 5 seconds, E-46).
Parameter EndedWithin = 5;

/// The seconds Reraise reads the issue's analyses at most, a tenth of a second apart, until the analysis it started is there.
Parameter RaisedWithin = 5;

/// The status the product gives an issue whose workflow action failed. Such an issue is not open again.
Parameter ActionError = "workflow action error";

/// Raises the product's issues for the KPI: one for each record the KPI counts that has none, and the closing of the issue of a
/// record it no longer counts. The product answers {kpi, totalImpactedRecords, newIssue, existIssue, closedIssue}.
ClassMethod Raise(kpiName As %String) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("POST", ..#Root _ "kpiissues", {"kpi":(kpiName)}, .reply)
}

/// Starts the analysis of the issue with the uid: the product queues it, and its issue analysis starts the issue's analysis item.
ClassMethod Analyze(issueUid As %String) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("POST", ..#Root _ "runissueanalysis/" _ $ZConvert(issueUid, "O", "URL"), {}, .reply)
}

/// The most characters of a decision's comment that the call sends: the length of the product's resolution note (inference from tracker #45).
Parameter CommentLength = 512;

/// Takes the decision of the issue with the uid: the product resumes the waiting process with the option's number. It is the one
/// call that takes a decision (AD-8), and the product answers it after about 5 seconds. The issue and its latest analysis must
/// both be in the status workflow, else the product refuses it. The comment is stored on the issue, cut to CommentLength
/// characters (Body). When the product answers with an error, the issue's status is read again: a choice that reads taken (Taken)
/// is no error, because the product applied it before it answered, and a repeated call for it is no error either. Any other
/// status, an issue the product does not hold, or a status that cannot be read keeps the call's own error.
ClassMethod Complete(issueUid As %String, optionNumber As %String, comment As %String = "") As %Status
{
    Set sc = ##class(OcuDocket.Product.Client).Send("POST", ..#Root _ "completeissueworkflow/" _ $ZConvert(issueUid, "O", "URL"), ..Body(optionNumber, comment), .reply)
    If $$$ISOK(sc) Quit sc
    Set taken = 0
    Try {
        Set taken = ..Taken(..StatusOf(issueUid))
    } Catch {
        Set taken = 0
    }
    Quit $Select(taken: $$$OK, 1: sc)
}

/// The body of the call that takes a decision: the selected option's number as text, and the comment cut to CommentLength
/// characters.
ClassMethod Body(optionNumber As %String, comment As %String = "") As %DynamicObject
{
    Quit {"selectedOption":(optionNumber _ ""), "comment":($Extract(comment _ "", 1, ..#CommentLength))}
}

/// Whether the issue status says a choice was taken: Triggered (the product applied it and waits for the process's report) or
/// ActionError (the process reported that the action failed). Closed is not taken: a withdrawal closes an issue too.
ClassMethod Taken(status As %String) As %Boolean
{
    Quit (status = ..#Triggered) || (status = ..#ActionError)
}

/// Closes each issue of the list (an array of uids) in parallel: one work unit of the work manager for each, running CloseOne.
/// The first error is the error. An empty list makes no call.
ClassMethod Close(issueUids As %DynamicArray) As %Status
{
    If issueUids.%Size() = 0 Quit $$$OK
    Set queue = $SYSTEM.WorkMgr.%New()
    If '$IsObject(queue) Quit $$$ERROR($$$GeneralError, "The work manager cannot be started.")
    Set sc = $$$OK
    Set iterator = issueUids.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .issueUid) {
        Set sc = queue.Queue("##class(OcuDocket.Product.Issues).CloseOne", issueUid)
    }
    Set synced = queue.Sync()
    Quit $Select($$$ISERR(sc): sc, 1: synced)
}

/// Closes the issue with the uid. A call the product refuses is no error when the issue reads closed afterwards: the product
/// refuses the close of an issue that is closed already.
ClassMethod CloseOne(issueUid As %String) As %Status
{
    Set sc = ##class(OcuDocket.Product.Client).Send("POST", ..#Root _ "closeissue/" _ $ZConvert(issueUid, "O", "URL"), {}, .reply)
    If $$$ISERR(sc) && (..StatusOf(issueUid) = ..#Closed) Set sc = $$$OK
    Quit sc
}

/// Whether the product closed the issue itself: its status is Closed and its resolution type is NoLongerValid. An issue that
/// closeissue closed (manual) or a decision's report closed (bpl) is not. A table that cannot be read raises its error.
ClassMethod ClosedByProduct(issueUid As %String) As %Boolean
{
    If issueUid = "" Quit 0
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT COUNT(*) FROM " _ ..#IssueTable _ " WHERE uid = ? AND status = ? AND resolutionType = ?", issueUid, ..#Closed, ..#NoLongerValid)
    Do ..RaiseIfUnreadable(result, ..#IssueTable)
    Set found = result.%Next()
    Do ..RaiseIfUnreadable(result, ..#IssueTable)
    Quit found && (+result.%GetData(1) > 0)
}

/// The number of analyses of the issue with the uid (0 for an issue with none or an unknown uid). A table that cannot be read raises
/// its error. A re-raised issue has one analysis more for each try.
ClassMethod Analyses(issueUid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT COUNT(*) FROM " _ ..#AnalysisTable _ " WHERE issueId = (SELECT %ID FROM " _ ..#IssueTable _ " WHERE uid = ?)", issueUid)
    Do ..RaiseIfUnreadable(result, ..#AnalysisTable _ " or " _ ..#IssueTable)
    Set found = result.%Next()
    Do ..RaiseIfUnreadable(result, ..#AnalysisTable _ " or " _ ..#IssueTable)
    Quit $Select(found: +result.%GetData(1), 1: 0)
}

/// Writes the status of the issue with the uid through the data API and reads it back: the status the table holds afterwards must
/// be the one written, else the error names both. In production only the reconcile calls it (through EndLeft and Reraise).
ClassMethod SetStatus(issueUid As %String, status As %String) As %Status
{
    Set sc = ##class(OcuDocket.Product.DataApi).Update(..#DataPath, issueUid, {"status":(status)})
    If $$$ISERR(sc) Quit sc
    Set read = ..StatusOf(issueUid)
    If read '= status Quit $$$ERROR($$$GeneralError, "The issue " _ issueUid _ " reads " _ read _ " after its status was set to " _ status _ ".")
    Quit $$$OK
}

/// Ends the analysis that a close by the product left waiting. When the issue's latest analysis has the status Waiting, the issue's
/// status is written back to InWorkflow (SetStatus) and closeissue is called (CloseOne), which ends the analysis, its task and its
/// process; the latest analysis must then no longer read Waiting. ended is the number of analyses of the issue that were not
/// completed before the call less those after it, read until it is above 0 for EndedWithin seconds at most (the waiting process
/// completes once the close has cancelled it). An issue with no waiting analysis has nothing to end: the answer is OK with 0. An
/// analysis that still runs is not one to end (the reconcile leaves its record until it has settled, Settled).
/// left is the seconds of the reconcile run's time budget that are left when the method is called; empty means no limit. Once the
/// seconds that have passed since the call (Clock.Ticks) reach left, no further product call starts: the answer is an error that
/// names closeissue and the issue when the budget was spent before that call. The status write that comes first is not held back:
/// the caller checks the budget before it calls. closeissue and the wait for the analysis to end are bounded by their own limits
/// (Client.Timeout and EndedWithin), not by the budget: the product answers closeissue for a waiting analysis after about
/// 5 seconds (E-46), so a budget of a few seconds cannot cover it. waited is the seconds that close and wait took
/// (Clock.Ticks; 0 when closeissue was not started), for the caller to leave out of the budget it passes on to Reraise.
ClassMethod EndLeft(issueUid As %String, Output ended As %Integer, left As %Numeric = "", Output waited As %Numeric) As %Status
{
    Set ended = 0, waited = 0
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Try {
        Do ..Latest(issueUid, .status)
        If status = ..#Waiting {
            Set before = ..Unfinished(issueUid)
            Set sc = ..SetStatus(issueUid, ..#InWorkflow)
            If $$$ISOK(sc) && ..BudgetSpent(began, left) Set sc = $$$ERROR($$$GeneralError, "The run's time budget was spent before closeissue for the issue " _ issueUid)
            Set closeBegan = ##class(OcuDocket.Core.Clock).Ticks()
            If $$$ISOK(sc) Set sc = ..CloseOne(issueUid)
            If $$$ISOK(sc) {
                Do ..Latest(issueUid, .after)
                If after = ..#Waiting Set sc = $$$ERROR($$$GeneralError, "The latest analysis of the issue " _ issueUid _ " still waits after its close.")
            }
            Set ended = before - ..Unfinished(issueUid)
            For check = 1:1:(..#EndedWithin * 10) {
                If ($$$ISERR(sc)) || (ended > 0) Quit
                Hang 0.1
                Set ended = before - ..Unfinished(issueUid)
            }
            If $$$ISOK(sc) Set waited = ##class(OcuDocket.Core.Clock).Ticks() - closeBegan
        } Else {
            Set sc = $$$OK
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Raises the issue again: its status is written back to Open (SetStatus), then its analysis starts (Analyze), and the start is
/// read back: the issue must hold one analysis more than before within RaisedWithin seconds, else the answer is an error that
/// names the issue. A start the product refuses while the issue holds one analysis more anyway (its own minute task started it in
/// between, as step 4 of the reconcile allows) is no error. The issue is the one the product closed (ClosedByProduct) after
/// EndLeft ended its analysis. A table that cannot be read is answered as an error.
/// left is the seconds of the reconcile run's time budget that are left when the method is called; empty means no limit. Once the
/// seconds that have passed since the call (Clock.Ticks) reach left, no further product call starts: the answer is an error that
/// names the call not started and the issue, before the status write (nothing is written) or before runissueanalysis. The
/// read-back wait ends there too, after its first read, and then the answer is an error that says the issue holds no new analysis
/// when the budget was spent after runissueanalysis.
ClassMethod Reraise(issueUid As %String, left As %Numeric = "") As %Status
{
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Try {
        If ..BudgetSpent(began, left) {
            Set sc = $$$ERROR($$$GeneralError, "The run's time budget was spent before the status write that opens the issue " _ issueUid)
        } Else {
            Set before = ..Analyses(issueUid)
            Set sc = ..SetStatus(issueUid, ..#Open)
            If $$$ISOK(sc) && ..BudgetSpent(began, left) Set sc = $$$ERROR($$$GeneralError, "The run's time budget was spent before runissueanalysis for the issue " _ issueUid)
            If $$$ISOK(sc) {
                Set started = ..Analyze(issueUid)
                Set grown = (..Analyses(issueUid) > before), stopped = 0
                For check = 1:1:$Select($$$ISOK(started): ..#RaisedWithin * 10, 1: 0) {
                    If grown Quit
                    If ..BudgetSpent(began, left) Set stopped = 1 Quit
                    Hang 0.1
                    Set grown = (..Analyses(issueUid) > before)
                }
                If grown {
                    Set sc = $$$OK
                } ElseIf $$$ISERR(started) {
                    Set sc = started
                } ElseIf stopped {
                    Set sc = $$$ERROR($$$GeneralError, "The issue " _ issueUid _ " holds no new analysis when the run's time budget was spent after runissueanalysis")
                } Else {
                    Set sc = $$$ERROR($$$GeneralError, "The issue " _ issueUid _ " holds no new analysis " _ ..#RaisedWithin _ " seconds after runissueanalysis")
                }
            }
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Whether the seconds left of a run's budget are used up: left is not empty and the Clock.Ticks seconds since began reach it.
/// It reads the tick counter only, never an instant (AD-3).
ClassMethod BudgetSpent(began As %Numeric, left As %Numeric) As %Boolean [ Private ]
{
    Quit (left '= "") && ((##class(OcuDocket.Core.Clock).Ticks() - began) >= left)
}

/// The number of analyses of the issue that are not completed: the rows of OcuDocket_Product.Analysis that name it with
/// %IsCompleted 0. A table that cannot be read raises its error.
ClassMethod Unfinished(issueUid As %String) As %Integer [ Private ]
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE IssueUid = ? AND %IsCompleted = 0", issueUid)
    Do ..RaiseIfUnreadable(result, "OcuDocket_Product.Analysis")
    Set found = result.%Next()
    Do ..RaiseIfUnreadable(result, "OcuDocket_Product.Analysis")
    Quit $Select(found: +result.%GetData(1), 1: 0)
}

/// The status of the issue with the uid, or empty when there is no such issue. A table that cannot be read raises its error.
ClassMethod StatusOf(issueUid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT status FROM " _ ..#IssueTable _ " WHERE uid = ?", issueUid)
    Do ..RaiseIfUnreadable(result, ..#IssueTable)
    If 'result.%Next() {
        Do ..RaiseIfUnreadable(result, ..#IssueTable)
        Quit ""
    }
    Quit result.%GetData(1)
}

/// Whether the product holds an issue with the uid. A table that cannot be read raises its error.
ClassMethod Held(issueUid As %String) As %Boolean
{
    If issueUid = "" Quit 0
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT COUNT(*) FROM " _ ..#IssueTable _ " WHERE uid = ?", issueUid)
    Do ..RaiseIfUnreadable(result, ..#IssueTable)
    Set found = result.%Next()
    Do ..RaiseIfUnreadable(result, ..#IssueTable)
    Quit found && (+result.%GetData(1) > 0)
}

/// Raises the error of a statement that did not run, or whose row could not be fetched: its SQLCODE is below 0. The error names
/// the table and the SQLCODE.
ClassMethod RaiseIfUnreadable(result As %SQL.StatementResult, table As %String) [ Private ]
{
    If result.%SQLCODE < 0 $$$ThrowStatus($$$ERROR($$$GeneralError, "The table " _ table _ " cannot be read: SQLCODE " _ result.%SQLCODE))
}

/// Whether the issue can never be listed: it is closed or its workflow action failed, or its latest analysis (the highest run
/// sequence) failed or was terminated.
ClassMethod Spent(issueUid As %String) As %Boolean
{
    Set status = ..StatusOf(issueUid)
    If (status = ..#Closed) || (status = ..#ActionError) Quit 1
    Do ..Latest(issueUid, .analysisStatus)
    Quit (analysisStatus '= "") && ((","_..#EndedBad_",") [ (","_analysisStatus_","))
}

/// Whether the product can close the issue now: it holds no analysis, or its latest analysis has ended (completed, failed or
/// terminated) or waits on its workflow task. The product answers closeissue with a 500 while an analysis is running.
ClassMethod Settled(issueUid As %String) As %Boolean
{
    Do ..Latest(issueUid, .status)
    Quit (status = "") || (status = ..#Ended) || (status = ..#Waiting) || ((","_..#EndedBad_",") [ (","_status_","))
}

/// The recordCreatedTime of the issue's latest analysis (product UTC), as an instant in the form of Clock.Now(), or empty when
/// the issue has no analysis.
ClassMethod AnalysisStarted(issueUid As %String) As %String
{
    Do ..Latest(issueUid, , .created)
    If created = "" Quit ""
    Quit $Translate($Extract(created, 1, 19), " ", "T") _ "Z"
}

/// The issue of the KPI for the record that the reconcile works on: its uid, and whether it has any analysis. An issue that is
/// not closed comes before a closed one, and among issues of the same standing the lowest uid comes first. issueUid is empty
/// when the KPI has no issue for the object name and the record's uid.
ClassMethod IssueOf(kpiName As %String, objectName As %String, recordUid As %String, Output issueUid As %String, Output analyzed As %Boolean) As %Status
{
    Set issueUid = "", analyzed = 0
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 %ID, uid FROM " _ ..#IssueTable _ " WHERE triggerObjectId = ? AND impactedObjectType = ? AND impactedObjectId = ? ORDER BY CASE WHEN status = 'closed' THEN 1 ELSE 0 END, uid", kpiName, objectName, recordUid)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The issues of " _ kpiName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    If 'result.%Next() Quit $Select(result.%SQLCODE < 0: $$$ERROR($$$GeneralError, "The issues of " _ kpiName _ " cannot be read: SQLCODE " _ result.%SQLCODE), 1: $$$OK)
    Set issueId = result.%GetData(1), issueUid = result.%GetData(2)
    Set count = ..AnalysisCount(issueId)
    If count < 0 Quit $$$ERROR($$$GeneralError, "The analyses of the issue " _ issueUid _ " cannot be read.")
    Set analyzed = (count > 0)
    Quit $$$OK
}

/// Whether the issue's record is ready to be listed: the analysis with the highest run sequence has ended (its status is completed)
/// or waits on its workflow task (Waiting). It is the one read of the status that lists a record (AD-7): a decision is listed
/// when its issue's analysis is first found waiting. It reads the analysis only, not the issue's own status (Spent reads that).
/// The analysis of a job or a warning has no workflow task (AD-19), so it never has the status Waiting and for those records only
/// completed counts.
ClassMethod AnalysisReady(issueUid As %String) As %Boolean
{
    Do ..Latest(issueUid, .status)
    Quit (status = ..#Ended) || (status = ..#Waiting)
}

/// Whether the issue waits on its workflow task: its status is InWorkflow and its latest analysis waits (Waiting). It is the issue
/// that closeissue closes, cleaning the analysis, the task and the waiting process (E-46). An issue in another workflow status
/// (the action triggered, failed or succeeded), or in the status InWorkflow with an analysis that did not wait, is not it.
ClassMethod WaitsOnWorkflow(issueUid As %String) As %Boolean
{
    If ..StatusOf(issueUid) '= ..#InWorkflow Quit 0
    Do ..Latest(issueUid, .status)
    Quit (status = ..#Waiting)
}

/// The status and the creation time of the issue's analysis with the highest run sequence. Both are empty when the issue has no
/// analysis. A table that cannot be read raises its error.
ClassMethod Latest(issueUid As %String, Output status As %String, Output created As %String) [ Private ]
{
    Set status = "", created = ""
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 status, recordCreatedTime FROM " _ ..#AnalysisTable _ " WHERE issueId = (SELECT %ID FROM " _ ..#IssueTable _ " WHERE uid = ?) ORDER BY runSequence DESC", issueUid)
    Do ..RaiseIfUnreadable(result, ..#AnalysisTable _ " or " _ ..#IssueTable)
    If 'result.%Next() {
        Do ..RaiseIfUnreadable(result, ..#AnalysisTable _ " or " _ ..#IssueTable)
        Quit
    }
    Set status = result.%GetData(1), created = result.%GetData(2)
}

/// The number of analyses of the issue with the ID, or -1 when they cannot be read.
ClassMethod AnalysisCount(issueId As %String) As %Integer [ Private ]
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT COUNT(*) FROM " _ ..#AnalysisTable _ " WHERE issueId = ?", issueId)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.%GetData(1)
}

}
