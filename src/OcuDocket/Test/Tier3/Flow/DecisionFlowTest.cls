/// Pins the whole chain of a decision through the product's issue flow (OcuDocket.Product.Analysis, AD-8 as amended and AD-9) on an
/// installed instance of a stack, with the test decision zz-test-decision and the test job zz-test-job (records of OcuCandidate, the
/// fixture OcuDocket.Test.Product.CandidateKpiFixture). The product raises one issue for each, starts an analysis for each, and the
/// decision's analysis writes its options, sends its task to OcuDocket Workflow and waits. A choice taken through
/// the decisions area (which has the product's completeissueworkflow called) resumes it: it sends the Approve command to OcuDocket Changes, waits until the issue
/// reads workflow action triggered and reports the result, and the product closes the issue (U-103 condition 3: the issue ends
/// closed, and no error of the process is in the event log). STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on,
/// creates the permanent custom object OcuCandidate, creates and deletes product issues, analyses, options and tasks, plants the
/// two test plug-ins in the instance's Python package for one test, and plants the decision's plug-in alone for the Approve of
/// another, restarting the change item before and after that Approve (the files exist only while they are needed). It runs only where
/// an install has ended and stops at once on any other instance, before any change. The install's record ^OcuDocket.Config is put
/// back and the fixture's classes are removed when the class ends. Each test makes its own records, and the fixture's teardown
/// leaves nothing waiting: it closes a waiting issue, then deletes its options, its analyses and the issue. The helpers of the
/// reconcile's tier 3 class are ReconcileTest's. The class prints decision_ready_seconds=, job_ready_seconds= and
/// decision_close_seconds= (the seconds the polls counted, with no clock of their own).
Class OcuDocket.Test.Tier3.Flow.DecisionFlowTest Extends %UnitTest.TestCase
{

/// The helpers of the reconcile's tier 3 class and the fixture of the decision and the job.
Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The seconds a poll waits at most for an analysis to be ready for the reconcile (E-43 measured 22 to 58 seconds, and the
/// product allows 120; a loaded host takes longer, and a test waits for the product, it does not time it), and the seconds the
/// issue of a decision may take to read closed after the choice.
Parameter ReadyUntil = 240;

Parameter ClosedWithin = 30;

/// The files of the plug-ins live only inside TestThePlantedPlugins...: the job that calls them answers through this node.
Parameter Node = "^IRIS.Temp.OcuDocketDecisionFlow";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ..Ready {
        Set sc = $ClassMethod(..#Fixture, "Unplant")
        Do ##class(OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest).Wipe()
        Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest).KpiName())
    }
    Do $ClassMethod(..#Fixture, "Unload")
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ##class(OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest).Wipe()
        Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Reset"), "the KPIs and the records start clean")
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ##class(OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest).Wipe()
        Do $ClassMethod(..#Fixture, "Reset")
    }
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// A reconcile sent through the gate, and the gate's answer asserted.
Method Reconcile() As OcuDocket.Flow.Outcome
{
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Quit outcome
}

/// The row of the test decision (or of another record of OcuCandidate): issueUid, listedAt, state, cause, lastUpdatedTime.
ClassMethod Row(uid As %String) As %DynamicObject
{
    Quit $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
}

/// The issues of the issue KPI as an array of {uid, status, description}.
ClassMethod Issues(kpiName As %String) As %DynamicArray
{
    Set rows = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, status, description FROM SC_Data.Issue WHERE triggerObjectId = ? ORDER BY %ID", kpiName)
    While result.%Next() {
        Do rows.%Push({"uid":(result.%Get("uid")), "status":(result.%Get("status")), "description":(result.%Get("description"))})
    }
    Quit rows
}

/// The analyses of the issue as an array of {sequence, status, processName, workflowId}, the lowest run sequence first.
ClassMethod Analyses(issueUid As %String) As %DynamicArray
{
    Set rows = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT runSequence, status, processName, workflowId FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId = (SELECT %ID FROM SC_Data.Issue WHERE uid = ?) ORDER BY runSequence", issueUid)
    While result.%Next() {
        Do rows.%Push({"sequence":(result.%Get("runSequence")), "status":(result.%Get("status")), "processName":(result.%Get("processName")), "workflowId":(result.%Get("workflowId"))})
    }
    Quit rows
}

/// The status of the analysis with the highest run sequence of the issue, or none.
ClassMethod LatestStatus(issueUid As %String) As %String
{
    Set rows = ..Analyses(issueUid)
    If rows.%Size() = 0 Quit "none"
    Quit rows.%Get(rows.%Size() - 1).status
}

/// Waits up to seconds for the latest analysis of the issue to have one of the statuses (a comma separated list), polling every
/// second, and answers its status then and the seconds the polls counted in waited.
ClassMethod WaitAnalysis(issueUid As %String, statuses As %String, seconds As %Integer, Output waited As %Integer) As %String
{
    Set status = ""
    For waited = 0:1:seconds {
        Set status = ..LatestStatus(issueUid)
        If $ListFind($ListFromString(statuses), status) Quit
        Hang 1
    }
    Quit status
}

/// Waits up to seconds for the status of the issue, polling every half second, and answers the status then. polls is the number of
/// polls, which count half seconds.
ClassMethod WaitIssue(issueUid As %String, status As %String, seconds As %Integer, Output polls As %Integer) As %String
{
    Set now = ""
    For polls = 0:1:(seconds * 2) {
        Set now = ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
        If now = status Quit
        Hang 0.5
    }
    Quit now
}

/// How many Approve commands for the candidate reached OcuDocket Changes after the message header mark (any option when optionId
/// is empty).
ClassMethod Approves(mark As %Integer, candidateUid As %String, optionId As %String = "") As %Integer
{
    Set sql = "SELECT COUNT(*) AS n FROM Ens.MessageHeader h JOIN OcuDocket_Flow.Approve a ON a.%ID = h.MessageBodyId WHERE h.MessageBodyClassName = 'OcuDocket.Flow.Approve' AND h.TargetConfigName = ? AND h.ID > ? AND a.CandidateUid = ?"
    Set item = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    If optionId = "" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, sql, item, mark, candidateUid)
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, sql _ " AND a.OptionId = ?", item, mark, candidateUid, optionId)
    }
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// How many entries of the event log written after the mark have the type (2 an error, 3 a warning, 4 information), come from the
/// item and contain the text (character for character); an empty text matches every entry. The text condition is left out of the
/// statement for an empty text, because an empty parameter reaches SQL as NULL and would match no entry.
ClassMethod Logged(mark As %Integer, type As %Integer, item As %String, text As %String = "") As %Integer
{
    Set sql = "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND Type = ? AND ConfigName = ?"
    If text = "" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, sql, mark, type, item)
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, sql _ " AND Text [ ?", mark, type, item, text)
    }
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// The first entry of the event log written after the mark that has the type, comes from the item and contains the text, or empty.
ClassMethod LoggedText(mark As %Integer, type As %Integer, item As %String, text As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 Text FROM Ens_Util.Log WHERE ID > ? AND Type = ? AND ConfigName = ? AND Text [ ? ORDER BY ID", mark, type, item, text)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// How many workflow tasks wait (the task's status is not complete), on the whole instance.
ClassMethod IncompleteTasks() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM EnsLib_Workflow.TaskResponse WHERE TaskStatus_IsComplete = 0")
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// Writes the open test decision (the test job when job is 1), reconciles once and answers the uid of its issue: the product holds
/// one issue of the KPI for it, with one analysis that the analysis item runs. decision is the uid of the test decision, the
/// fixture's Uid when it is empty.
Method Raise(job As %Boolean, Output issueUid As %String, decision As %String = "")
{
    Set fixture = ..#Fixture
    Set issueUid = ""
    If job {
        Set uid = $Parameter(fixture, "JobUid"), kpi = $Parameter(fixture, "JobKpiName")
        Do $$$AssertStatusOK($ClassMethod(fixture, "RecordItem", uid, $Parameter(fixture, "JobKind"), "open", $ClassMethod(fixture, "JobItem"), "jobs"), "the open test job is stored")
    } Else {
        Set uid = $Select(decision '= "": decision, 1: $Parameter(fixture, "Uid")), kpi = $Parameter(fixture, "KpiName")
        Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open test decision is stored")
    }
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Set issues = ..Issues(kpi)
    Do $$$AssertEquals(issues.%Size(), 1, "raise: the KPI " _ kpi _ " holds one issue")
    If issues.%Size() '= 1 Quit
    Set issueUid = issues.%Get(0).uid
    Do $$$AssertEquals(..Row(uid).issueUid, issueUid, "raise: the record holds its issue")
}

Method TestADecisionAndAJobAreEachRaisedWithOneIssueAndOneAnalysis()
{
    If '..Guard() Quit
    Set fixture = ..#Fixture
    Do ..Raise(0, .decisionIssue)
    Do ..Raise(1, .jobIssue)
    If (decisionIssue = "") || (jobIssue = "") Quit
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: the reconcile is applied")
    Do $$$AssertEquals(..Issues($Parameter(fixture, "KpiName")).%Size(), 1, "the decision still has one issue")
    Do $$$AssertEquals(..Issues($Parameter(fixture, "JobKpiName")).%Size(), 1, "and the job still has one issue")
    For issueUid = decisionIssue, jobIssue {
        Set analyses = ..Analyses(issueUid)
        Do $$$AssertEquals(analyses.%Size(), 1, "the issue " _ issueUid _ " has one analysis")
        Do $$$AssertEquals(analyses.%Get(0).processName, "OcuDocket Analysis", "which the analysis item runs")
    }
    // Every KPI label and description is 128 characters or fewer; the job's catalog texts are short, so none was cut.
    For name = $Parameter(fixture, "KpiName"), $Parameter(fixture, "JobKpiName") {
        Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(name, .definition), "the product holds the definition of " _ name)
        Do $$$AssertTrue($Length(definition.label) <= 128, "its label has 128 characters or fewer: " _ $Length(definition.label))
        Do $$$AssertTrue($Length(definition.description) <= 128, "its description has 128 characters or fewer: " _ $Length(definition.description))
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get($Parameter(fixture, "JobKpiName"), .job), "the product holds the job's definition")
    For text = job.label, job.description {
        Do $$$AssertNotEquals($Extract(text, $Length(text)), $Char(8230), "the job's text is whole, not cut: " _ text)
    }
    For key = "zz-test-job.issue.name", "zz-test-job.issue.counted" {
        Do $$$AssertTrue($Length(##class(OcuDocket.Text.Renderer).Render(key)) <= 128, key _ " has 128 characters or fewer in the catalog")
    }
    For issueUid = decisionIssue, jobIssue {
        Do $$$AssertTrue($Length(..IssueTitle(issueUid)) <= 128, "the title of the issue " _ issueUid _ " has 128 characters or fewer")
    }
    // The analyses are let end, so that the fixture leaves nothing running.
    Do $$$AssertEquals(..WaitAnalysis(decisionIssue, "workflow", ..#ReadyUntil, .waited), "workflow", "the decision's analysis waits on its task (" _ waited _ " s)")
    Do $$$AssertEquals(..WaitAnalysis(jobIssue, "completed", ..#ReadyUntil, .waited), "completed", "the job's analysis ends (" _ waited _ " s)")
}

/// The title of the issue.
ClassMethod IssueTitle(issueUid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT description FROM SC_Data.Issue WHERE uid = ?", issueUid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

Method TestTheDecisionWritesItsOptionsAndItsTaskAndIsListedOnce()
{
    If '..Guard() Quit
    Set fixture = ..#Fixture, uid = $Parameter(fixture, "Uid")
    Set tasks = ..IncompleteTasks()
    Do ..Raise(0, .issueUid)
    If issueUid = "" Quit
    Set version = $ClassMethod(..#Helpers, "Version")
    Do $$$AssertEquals(..Row(uid).listedAt, "", "raise: the decision is not listed")
    Set status = ..WaitAnalysis(issueUid, "workflow,completed,failed,terminated", ..#ReadyUntil, .waited)
    Do $$$LogMessage("decision_ready_seconds=" _ waited)
    Do $$$AssertEquals(status, "workflow", "the analysis waits on its task: " _ status)
    Set analysis = $ClassMethod(fixture, "LatestAnalysis", issueUid)
    Do $$$AssertEquals(analysis.scenarios.%Size(), 3, "one option for each option of the decision")
    Set recommended = 0, numbers = ""
    Set iterator = analysis.scenarios.%GetIterator()
    While iterator.%GetNext(.index, .scenario) {
        Set recommended = recommended + scenario.recommended
        Set numbers = numbers _ $Select(numbers = "": "", 1: ",") _ scenario.number
        Do $$$AssertTrue($Length(scenario.name) <= 64, "the name of the option " _ scenario.number _ " has 64 characters or fewer: " _ $Length(scenario.name))
        Do $$$AssertTrue($Length(scenario.description) <= 512, "its description has 512 characters or fewer: " _ $Length(scenario.description))
        If scenario.recommended Do $$$AssertEquals(scenario.number, 1, "the recommended option is the one with the label recommended")
    }
    Do $$$AssertEquals(numbers, "1,2,3", "the option numbers are the product numbers of the options")
    Do $$$AssertEquals(recommended, 1, "exactly one option is recommended")
    Do $$$AssertEquals(analysis.recommendation, 1, "and the analysis's recommendation is its number")
    Set first = analysis.scenarios.%Get(0)
    Do $$$AssertEquals($Extract(first.name, $Length(first.name)), $Char(8230), "the name of 80 characters is cut and ends in the ellipsis")
    Do $$$AssertNotEquals(analysis.workflowId, "", "the product holds the id of the task")
    Do $$$AssertEquals(..IncompleteTasks(), tasks + 1, "one task waits")
    Set task = ##class(%SQL.Statement).%ExecDirect(, "SELECT ""%Subject"" AS subject, ""%Actions"" AS actions FROM EnsLib_Workflow.TaskResponse WHERE %ID = ?", analysis.workflowId)
    Set there = task.%Next()
    Do $$$AssertTrue(there, "the task is there")
    If there {
        Do $$$AssertEquals(task.subject, "Stop buying 172 lines.", "its subject is the decision's title")
        Do $$$AssertEquals(task.actions, "1,2,3", "and its actions are the option numbers")
    }
    Do $$$AssertEquals(..IssueStatus(issueUid), "workflow", "the issue is in the status workflow")

    // Listed once: the first reconcile after the wait lists it and moves the state version once; the second writes nothing.
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "listing: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "listing: with changed 1")
    Set row = ..Row(uid)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "listing: the decision is listed: " _ row.listedAt)
    Do $$$AssertEquals(row.state, "open", "listing: and open")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "listing: the state version moved once")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Changed, 0, "again: the second reconcile changes nothing")
    Do $$$AssertEquals(..Row(uid).listedAt, row.listedAt, "again: listedAt was set once")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "again: and the state version did not move again")
}

/// The status of the issue, by its uid.
ClassMethod IssueStatus(issueUid As %String) As %String
{
    Quit ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
}

Method TestAJobEndsItsAnalysisWithNoOptionAndNoTaskAndIsListed()
{
    If '..Guard() Quit
    Set fixture = ..#Fixture, uid = $Parameter(fixture, "JobUid")
    Set tasks = ..IncompleteTasks()
    Do ..Raise(1, .issueUid)
    If issueUid = "" Quit
    Set version = $ClassMethod(..#Helpers, "Version")
    Set status = ..WaitAnalysis(issueUid, "completed,failed,terminated,workflow", ..#ReadyUntil, .waited)
    Do $$$LogMessage("job_ready_seconds=" _ waited)
    Do $$$AssertEquals(status, "completed", "the job's analysis ends completed: " _ status)
    Set analysis = $ClassMethod(fixture, "LatestAnalysis", issueUid)
    Do $$$AssertEquals(analysis.scenarios.%Size(), 0, "it holds no option")
    Do $$$AssertEquals(analysis.workflowId, "", "and no task")
    Do $$$AssertTrue(analysis.rootCause [ "The job zz-test_all is open.", "its root cause is the text of the kind: " _ analysis.rootCause)
    Do $$$AssertEquals(..IncompleteTasks(), tasks, "no task waits")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "listing: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "listing: with changed 1")
    Set row = ..Row(uid)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "listing: the job is listed: " _ row.listedAt)
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "listing: the state version moved once")
}

/// The decision chosen through the decisions area (U-103 condition 3; Story 10.5): the area writes the press record and calls
/// completeissueworkflow, the issue ends closed, the record is settled, one Approve with the option keep (a leave-as-is: the change
/// item asks the planted plug-in of the test decision for its plan, which is empty) reached the change item, the state version moved
/// once, the decision's own analysis, uncompleted before the choice, has ended (no uncompleted process of it, and the product's record
/// of it reads completed), and the process wrote no error to the event log.
Method TestAChoiceThroughTheProductClosesTheIssueAndSettlesTheDecision()
{
    If '..Guard() Quit
    // The subject is all, the one the planted plug-in returns with no extra subject, so that the recompute after the Approve writes
    // no other record of the test decision.
    Set fixture = ..#Fixture, uid = $Piece($Parameter(fixture, "Uid"), "__") _ "__all"
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-test-decision"])
    // The recompute that follows the Approve also detects the pack-first list (step 2a). A recompute sent here writes its record once, so
    // that the state version moves after the choice only for the choice.
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .recomputed, 120), "a recompute writes the pack-first list's record first")
    Do ..Raise(0, .issueUid, uid)
    If issueUid = "" Quit
    Set status = ..WaitAnalysis(issueUid, "workflow,completed,failed,terminated", ..#ReadyUntil, .waited)
    Do $$$AssertEquals(status, "workflow", "the analysis waits on its task: " _ status)
    If status '= "workflow" Quit
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issueUid), 1, "one analysis of the decision's issue is uncompleted before the choice")
    // The pack-first list's analysis ends too, so that the reconcile below lists it and no later reconcile moves the version.
    Set lists = ..Issues(##class(OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest).KpiName())
    If lists.%Size() = 1 Do ..WaitAnalysis(lists.%Get(0).uid, "completed,failed,terminated,workflow", ..#ReadyUntil, .listWaited)
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Changed, 1, "the decision is listed")
    Do $$$AssertNotEquals(##class(OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest).Row().listedAt, "", "and so is the pack-first list, before the version is read")
    // The Approve asks the plug-in for the plan of every option, a leave-as-is included: the decision's plug-in is planted and the
    // change item restarted so that its job loads it; both are undone as soon as the Approve has answered.
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    Do $$$AssertStatusOK($ClassMethod(fixture, "PlantDecision"), "the test decision's plug-in is planted")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).RestartItem(changes), "the change item loads the package with it")
    Set mark =$ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "HeaderMark"), logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    Set version = $ClassMethod(..#Helpers, "Version")
    // No Approve press record of a test decision is left from an earlier run for this Approve to find (Action.PressOf).
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = 'OcuDocket.Flow.Approve' AND RestsOn %STARTSWITH ?", "{""uid"":""zz-test-")
    Set body = "{}", httpStatus = ""
    Try {
        Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/decisions/" _ uid _ "/approve", "POST", .httpStatus, .contentType, "{""optionId"":""keep"",""amountShown"":null}", "screen")
    } Catch exception {
        Do $$$AssertFailure("the Approve raised " _ exception.DisplayString())
    }
    Do $$$AssertStatusOK($ClassMethod(fixture, "Unplant"), "the plug-ins are removed and the web jobs recycled")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).RestartItem(changes), "the change item loads the package without it")
    Do $$$AssertEquals($Extract(httpStatus, 1, 3) _ "|" _ {}.%FromJSON(body).data.outcome, "200|applied", "the area takes the choice through completeissueworkflow and answers applied: " _ $Extract(body, 1, 300))
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "the state version moved once")
    Set final = ..WaitIssue(issueUid, "closed", ..#ClosedWithin, .polls)
    Do $$$LogMessage("decision_close_seconds=" _ (polls / 2) _ " after the call returned")
    Do $$$AssertEquals(final, "closed", "the issue ends closed within " _ ..#ClosedWithin _ " seconds: " _ final)
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state, "settled", "the record is settled")
    Do $$$AssertEquals(..Approves(mark, uid), 1, "one Approve for the decision reached OcuDocket Changes")
    Do $$$AssertEquals(..Approves(mark, uid, "keep"), 1, "and it holds the option keep")
    Do $$$AssertEquals(..Logged(logMark, 4, "OcuDocket Analysis", "its result is reported as success"), 1, "the process reported the result once, as a success")
    Set reported = ..LoggedText(logMark, 4, "OcuDocket Analysis", "read workflow action triggered after")
    // The Approve returns only once the issue has left the workflow (Action.AwaitAction), so the process finds the status workflow
    // action triggered at its first read (measured: after 0 polls); with no such wait it would poll until the product moves the status.
    Do $$$AssertTrue($Match(reported, ".*after [0-2] polls.*"), "and it read the status workflow action triggered at once, within 2 polls: " _ reported)
    // The reconcile does not fail a settled record, and nothing waits on the instance once the process has ended.
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "a later reconcile is applied")
    Do $$$AssertEquals(..Row(uid).state, "settled", "and the record is still settled")
    For tries = 1:1:20 {
        If $ClassMethod(..#Helpers, "Waiting") = 0 Quit
        Hang 1
    }
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Waiting"), 0, "no task and no analysis process waits")
    // Waiting counts the processes and tasks of the whole instance, and the product's analyses of the warning kind only: this
    // decision's own analysis is read by its issue, as its process and as the product's record of it.
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issueUid), 0, "the real Approve leaves no analysis of the decision's issue uncompleted")
    Set ended = $ClassMethod(fixture, "LatestAnalysis", issueUid).%Get("status")
    Do $$$AssertEquals(ended, "completed", "the product's analysis of the decision's issue has ended: " _ ended)
    // Once the process has ended: its entries are counted (an empty text counts every entry of the type), and none is an error
    // or a warning.
    Do $$$AssertTrue(..Logged(logMark, 4, "OcuDocket Analysis") >= 1, "the process's information entries are counted")
    Do $$$AssertEquals(..Logged(logMark, 2, "OcuDocket Analysis"), 0, "the analysis process wrote no error to the event log")
    Do $$$AssertEquals(..Logged(logMark, 3, "OcuDocket Analysis"), 0, "and no warning")
}

/// With the plug-ins planted and step 2a on: the scan lists both, the decision's plan for cancel holds a set, a create and a delete,
/// half a set and keep nothing, and the job's plan leaves the left-out row. A job of its own makes the calls: the packages
/// of this process were loaded before the files were planted, so the bridge refuses this process once the files exist.
Method TestThePlantedPluginsAreListedAndTheirPlansHoldWhatTheyShould()
{
    If '..Guard() Quit
    Set fixture = ..#Fixture, node = ..#Node
    Kill @node
    Do $$$AssertStatusOK($ClassMethod(fixture, "Plant"), "the two test plug-ins are planted")
    Set finished = 0
    Try {
        Job ##class(OcuDocket.Test.Tier3.Flow.DecisionFlowTest).PlanWorker(node)
        Set finished = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 90)
    } Catch exception {
        Do $$$AssertFailure("the planted plug-in test raised " _ exception.DisplayString())
    }
    Do $$$AssertStatusOK($ClassMethod(fixture, "Unplant"), "the plug-ins are removed and the web jobs recycled")
    Do $$$AssertTrue(finished, "the job answered")
    Do $$$AssertEquals($Get(@node@("error")), "", "with no error: " _ $Get(@node@("error")))
    Set listed = $Get(@node@("listed"))
    Do $$$AssertTrue(listed [ "kinds/zz-test-decision/2a", "the scan lists the decision plug-in of the group kinds at step 2a: " _ listed)
    Do $$$AssertTrue(listed [ "jobs/zz-test-job/2a", "and the job plug-in of the group jobs at step 2a: " _ listed)
    Do $$$AssertEquals($Get(@node@("uids")), "zz-test-job__all,zz-test-decision__all", "detect finds one job and one decision, in the scan's order (group, then id), with their uids")
    Do $$$AssertEquals($Get(@node@("cancel")), "set,create,delete", "the plan of cancel holds a set, a create and a delete")
    Do $$$AssertEquals($Get(@node@("cancelCreated")), "zz-test-decision__all__2", "the created line has the uid of its place")
    Do $$$AssertEquals($Get(@node@("half")), "set", "the plan of half holds a set")
    Do $$$AssertEquals($Get(@node@("keep")), "", "the plan of keep holds nothing")
    Do $$$AssertEquals($Get(@node@("job")), "delete zz-test-lot-1,delete zz-test-lot-2", "the job's plan deletes every row but the left-out one")
    Do $$$AssertNotTrue($Get(@node@("job")) [ "zz-test-lot-left", "and leaves the left-out row alone")
    Kill @node
}

/// The job of the test above: scans the plug-ins, detects the two test candidates and works their plans, and leaves the answers in
/// the node. It always reports done.
ClassMethod PlanWorker(node As %String)
{
    Try {
        Set bridge = "OcuDocket.Rules.Bridge"
        Set sc = $ClassMethod(bridge, "Plugins", .scanned)
        If $$$ISERR(sc) {
            Set @node@("error") = $System.Status.GetErrorText(sc)
        } Else {
            Set listed = "", mine = []
            Set iterator = scanned.%GetIterator()
            While iterator.%GetNext(.index, .plugin) {
                Set listed = listed _ $Select(listed = "": "", 1: ",") _ plugin.group _ "/" _ plugin.id _ "/" _ plugin.step
                If (plugin.id = "zz-test-decision") || (plugin.id = "zz-test-job") Do mine.%Push(plugin)
            }
            Set @node@("listed") = listed
            Set sc = $ClassMethod(bridge, "Call", "ocudocket.plugins:detect", [(mine), {}, {}, null], .found)
            If $$$ISOK(sc) Do ..Plans(node, mine, found, bridge)
            If $$$ISERR(sc) Set @node@("error") = $System.Status.GetErrorText(sc)
        }
    } Catch exception {
        Set @node@("error") = exception.DisplayString()
    }
    Set @node@("done") = 1
}

/// The plans of the detected candidates, written to the node as text lines.
ClassMethod Plans(node As %String, plugins As %DynamicArray, found As %DynamicArray, bridge As %String) [ Private ]
{
    Set uids = ""
    Set iterator = found.%GetIterator()
    While iterator.%GetNext(.index, .candidate) {
        Set uids = uids _ $Select(uids = "": "", 1: ",") _ candidate.uid
        Set item = ""
        Set pluginIterator = plugins.%GetIterator()
        While pluginIterator.%GetNext(.place, .plugin) {
            If plugin.id = candidate.kind Set item = plugin
        }
        If candidate.group = "kinds" {
            For option = "cancel", "half", "keep" {
                Set sc = $ClassMethod(bridge, "Call", "ocudocket.plugins:plan", [(item), {}, {}, (candidate), (option)], .plan)
                If $$$ISERR(sc) Set @node@("error") = $System.Status.GetErrorText(sc) Continue
                Set ops = ""
                Set operations = plan.operations.%GetIterator()
                While operations.%GetNext(.at, .operation) {
                    Set ops = ops _ $Select(ops = "": "", 1: ",") _ operation.op
                    If (option = "cancel") && (operation.op = "create") Set @node@("cancelCreated") = operation.uid
                }
                Set @node@(option) = ops
            }
        } Else {
            Set sc = $ClassMethod(bridge, "Call", "ocudocket.plugins:plan", [(item), {}, {}, (candidate), null], .plan)
            If $$$ISERR(sc) Set @node@("error") = $System.Status.GetErrorText(sc) Continue
            Set ops = ""
            Set operations = plan.operations.%GetIterator()
            While operations.%GetNext(.at, .operation) {
                Set ops = ops _ $Select(ops = "": "", 1: ",") _ operation.op _ " " _ operation.uid
            }
            Set @node@("job") = ops
        }
    }
    Set @node@("uids") = uids
}

}
