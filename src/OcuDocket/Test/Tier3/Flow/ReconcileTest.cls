/// Pins the reconcile (OcuDocket.Flow.Reconcile) and the analysis item (OcuDocket.Product.Analysis) through the product's issue
/// chain on an installed instance of a stack: an open record of the test kind zz-test-warning is raised as an issue by the
/// product's KPI, analyzed by OcuDocket Analysis with no task, ended by the product's minute task and then listed; when the product
/// then closes its issue as no longer valid, the reconcile raises the same issue again (Story 32.1). STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: it switches step 1 on, creates and deletes product issues and analyses, and revokes and grants the
/// service account's select on the head cube's listing. It runs only where an install has ended and stops at once on any other
/// instance, before any change. The install's record ^OcuDocket.Config is put back and the fixture's classes are removed when the
/// class ends.
Class OcuDocket.Test.Tier3.Flow.ReconcileTest Extends %UnitTest.TestCase
{

/// The seconds between two polls of the analysis, and the seconds the poll waits at most for the product's minute task.
Parameter PollEvery = 2;

Parameter PollUntil = 150;

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).Reset(), "the KPI and the records start clean")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Reset()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The outcome of a reconcile sent through the gate. An outcome of none when none came.
Method Reconcile() As OcuDocket.Flow.Outcome
{
    Set outcome = ..ReconcileOutcome(.sc)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Quit outcome
}

/// A reconcile sent through the gate, for the tier 3 classes that withdraw and fail records: its outcome (of none when none came)
/// and the gate's status.
ClassMethod ReconcileOutcome(Output sc As %Status) As OcuDocket.Flow.Outcome
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Reconcile).%New(), .outcome, 120)
    If '$IsObject($Get(outcome)) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

/// Brings the candidate records to what a recompute leaves, for a stage whose first press runs a recompute (the Approve's, the
/// Confirm's): a recompute through the gate writes every record the data asks for and an earlier class may have wiped (the pack
/// list's, whose first writer is otherwise that press), then a reconcile is sent every 5 seconds until no open record waits to be
/// listed and no listed open record is due to fail (Reconciler.Immediate answers 0), for at most polls polls, and the queued
/// reconciles are settled. A press that follows moves the state version once (its own change), because no open record is left for
/// the reconcile after it to start or list. Confirmed records that wait to be listed and issues due to close are not waited for
/// (Reconciler.Pending covers them). The status is an error that says what did not settle.
ClassMethod SettleCandidates(polls As %Integer = 40) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    If $$$ISERR(sc) Quit sc
    If '$IsObject($Get(outcome)) || (outcome.Outcome '= "applied") Quit $$$ERROR($$$GeneralError, "The recompute of the settle was not applied: " _ $Select($IsObject($Get(outcome)): outcome.Outcome, 1: "no outcome") _ ".")
    For poll = 1:1:polls {
        Set outcome = ..ReconcileOutcome(.sc)
        If $$$ISERR(sc) Quit
        If '##class(OcuDocket.Flow.Reconciler).Immediate() Quit
        Hang 5
    }
    If $$$ISERR(sc) Quit sc
    If ##class(OcuDocket.Flow.Reconciler).Immediate() Quit $$$ERROR($$$GeneralError, "A record still waits to be listed after " _ (polls * 5) _ " seconds of reconciles.")
    Quit ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0)
}

/// Waits until the latest analysis of the issue with the uid (the highest run sequence) has ended (completed, failed or
/// terminated), for at most PollUntil seconds, and answers its status.
ClassMethod WaitEnded(issueUid As %String) As %String
{
    Set status = "none"
    For waited = 0:..#PollEvery:..#PollUntil {
        Set status = "none", sequence = ""
        Set iterator = ..Analyses(issueUid).%GetIterator()
        While iterator.%GetNext(.index, .analysis) {
            If (sequence = "") || (analysis.sequence > sequence) Set sequence = analysis.sequence, status = analysis.status
        }
        If (status = "completed") || (status = "failed") || (status = "terminated") Quit
        Hang ..#PollEvery
    }
    Quit status
}

/// What still waits in the product: the analyses of the KPI's issues that have not ended, and, on the whole instance, the
/// workflow tasks that are not complete and the incomplete processes of the analysis item. 0 when nothing waits, and -1 when a
/// count cannot be read. The instance counts assume the quiet stack the tier 3 classes run on.
ClassMethod Waiting() As %Integer
{
    Set waiting = 0
    Set analyses = ..Analyses()
    Set iterator = analyses.%GetIterator()
    While iterator.%GetNext(.index, .analysis) {
        If (analysis.status '= "completed") && (analysis.status '= "failed") && (analysis.status '= "terminated") Set waiting = waiting + 1
        If analysis.workflowId '= "" Set waiting = waiting + 1
    }
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM EnsLib_Workflow.TaskResponse WHERE TaskStatus_IsComplete = 0")
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Set waiting = waiting + result.n
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0")
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit waiting + result.n
}

/// Gives the writer the result of a recompute that ran the test kind and returned the candidates (an array of candidates, [] for
/// none): the open and confirmed records of the kind that are not returned are withdrawn. changed is 1 when a record was written.
ClassMethod WriteRan(candidates As %DynamicArray, Output changed As %Boolean) As %Status
{
    Set kind = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Kind")
    Set group = $Parameter("OcuDocket.Ops.OcuHumidPeriodObject", "CandidateGroups")
    Quit ##class(OcuDocket.Flow.CandidateWriter).Write({"ran":[{"group":(group), "id":(kind), "step":"1"}], "candidates":(candidates)}, .changed)
}

/// A candidate of the test kind for the subject, as a recompute returns it.
ClassMethod Candidate(subject As %String) As %DynamicObject
{
    Set kind = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Kind")
    Quit {"kind":(kind), "group":($Parameter("OcuDocket.Ops.OcuHumidPeriodObject", "CandidateGroups")), "subject":(subject), "uid":(kind _ "__" _ subject), "fields":{"start":"2026-12-11T09:00:00Z", "hours":12, "highest":93, "dataTime":"2026-12-11T05:30:00Z"}}
}

/// Gives the open test record with the uid an issue of the test KPI that the test makes itself, by SQL, so that no analysis of
/// the product runs for it and no minute of the product's task decides the outcome: the head cube is built first, so the product
/// counts the record and leaves the issue alone; the issue has the status; when analysisStatus is not empty it has one analysis of
/// that status (completed, failed, terminated, or workflow with no task behind it: an analysis the product does not touch); and
/// the record holds the issue's uid
/// when recorded is 1. The caller stored the record with the fixture's Record. The fixture's Reset takes the issue away. The
/// fixture is the class of the kind's records: the warning's IssueKpiFixture unless another is given (CandidateKpiFixture).
ClassMethod SqlIssue(uid As %String, issueUid As %String, status As %String, analysisStatus As %String = "", recorded As %Boolean = 0, fixture As %String = "OcuDocket.Test.Product.IssueKpiFixture") As %Status
{
    Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "AddIssue", $Parameter(fixture, "KpiName"), issueUid, uid, status)
    If $$$ISOK(sc) && (analysisStatus '= "") Set sc = $ClassMethod(fixture, "AddAnalysis", issueUid, 1, analysisStatus)
    If $$$ISOK(sc) && recorded Set sc = ##class(OcuDocket.Flow.CandidateWriter).RecordIssue($Parameter(fixture, "Object"), uid, issueUid)
    Quit sc
}

/// The KPI's issues, as an array of {id, uid, type, record, description, status}.
ClassMethod Issues() As %DynamicArray
{
    Set rows = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID AS id, uid, impactedObjectType, impactedObjectId, description, status, triggerObjectId FROM SC_Data.Issue WHERE triggerObjectId = ? ORDER BY %ID", ##class(OcuDocket.Test.Product.IssueKpiFixture).#KpiName)
    While result.%Next() {
        Do rows.%Push({"id":(result.%Get("id")), "uid":(result.%Get("uid")), "type":(result.%Get("impactedObjectType")), "record":(result.%Get("impactedObjectId")), "description":(result.%Get("description")), "status":(result.%Get("status")), "trigger":(result.%Get("triggerObjectId"))})
    }
    Quit rows
}

/// The analyses of the KPI's issues, or of its one issue with the uid when issueUid is given, as an array of {id, issue, sequence,
/// status, processName, text, workflowId, severity}. A test that moves an issue off its record names the issue: the product's
/// minute task then raises a second issue for the record and analyzes it.
ClassMethod Analyses(issueUid As %String = "") As %DynamicArray
{
    Set rows = []
    Set kpi = ##class(OcuDocket.Test.Product.IssueKpiFixture).#KpiName
    Set sql = "SELECT %ID AS id, issueId, runSequence, status, processName, rootCauseAnalysis, workflowId, severity FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE triggerObjectId = ?" _ $Select(issueUid '= "": " AND uid = ?", 1: "") _ ") ORDER BY %ID"
    Set result = $Select(issueUid '= "": ##class(%SQL.Statement).%ExecDirect(, sql, kpi, issueUid), 1: ##class(%SQL.Statement).%ExecDirect(, sql, kpi))
    While result.%Next() {
        Do rows.%Push({"id":(result.%Get("id")), "issue":(result.%Get("issueId")), "sequence":(result.%Get("runSequence")), "status":(result.%Get("status")), "processName":(result.%Get("processName")), "text":(result.%Get("rootCauseAnalysis")), "workflowId":(result.%Get("workflowId")), "severity":(result.%Get("severity"))})
    }
    Quit rows
}

/// How many action scenarios the product holds, of any analysis.
ClassMethod Scenarios() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.ActionScenario")
    Do result.%Next()
    Quit +result.n
}

/// The row of the test record: an object that holds found, issueUid, listedAt, state, cause and lastUpdatedTime. The fixture is
/// the class of the kind's records, as for SqlIssue.
ClassMethod Row(uid As %String, fixture As %String = "OcuDocket.Test.Product.IssueKpiFixture") As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow($Parameter(fixture, "Object"), "issueUid, listedAt, state, cause, lastUpdatedTime", uid)
}

/// The status of the analysis with the highest run sequence of the KPI's issues, or none.
ClassMethod LatestStatus() As %String
{
    Set analyses = ..Analyses()
    If analyses.%Size() = 0 Quit "none"
    Quit analyses.%Get(analyses.%Size() - 1).status
}

/// How many entries of the event log of the type (2 an error, 3 a warning), written after the mark, contain the text character
/// for character.
ClassMethod ErrorsLogged(mark As %Integer, text As %String, type As %Integer = 2) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND Type = ? AND Text [ ?", mark, type, text)
    Do result.%Next()
    Quit +result.n
}

/// The state version's change number.
ClassMethod Version() As %Integer
{
    Quit ##class(OcuDocket.Store.State).ChangeNumber()
}

/// Whether the text is an instant, YYYY-MM-DDTHH:MM:SSZ.
ClassMethod IsInstant(text As %String) As %Boolean
{
    Quit $Match(text, "[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z")
}

Method TestAnOpenWarningIsRaisedAnalyzedWithNoTaskAndListedOnce()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Set otherUid = "zz-test-other__zz-test_20261211T0900Z", withdrawnUid = "zz-test-warning__zz-test_20261211T1000Z"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", otherUid, "zz-test-other"), "an open record of a kind with no issue KPI is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", withdrawnUid, "zz-test-warning", "withdrawn"), "a withdrawn warning is stored")
    Set otherBefore = ..Row(otherUid).lastUpdatedTime, withdrawnBefore = ..Row(withdrawnUid).lastUpdatedTime
    Set scenarios = ..Scenarios(), version = ..Version()

    // Raise: one issue, one analysis, the issue recorded (the state version moves once for it), nothing listed.
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "raise: with changed 1, for the issue it recorded")
    Set issues = ..Issues()
    Do $$$AssertEquals(issues.%Size(), 1, "raise: the KPI has exactly one issue")
    Set issue = issues.%Get(0)
    Do $$$AssertEquals(issue.trigger, "OcuZzTestWarning", "raise: it is triggered by the KPI")
    Do $$$AssertEquals(issue.type, "OcuHumidPeriod", "raise: its impacted type is the head object")
    Do $$$AssertEquals(issue.record, uid, "raise: its impacted record is the warning")
    Do $$$AssertEquals(issue.description, ##class(OcuDocket.Text.Renderer).RenderForRecord("zz-test-warning.issue.counted", {}, 128), "raise: its title is the catalog title cut to 128")
    Do $$$AssertEquals($Extract(issue.description, $Length(issue.description)), $Char(8230), "raise: and it ends in the ellipsis")
    Set analyses = ..Analyses()
    Do $$$AssertEquals(analyses.%Size(), 1, "raise: it has exactly one analysis")
    Do $$$AssertEquals(analyses.%Get(0).processName, "OcuDocket Analysis", "raise: which the analysis item runs")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.issueUid, issue.uid, "raise: the record holds the issue's uid")
    Do $$$AssertEquals(row.listedAt, "", "raise: and is not listed")
    Do $$$AssertEquals(..Version(), version + 1, "raise: the state version moved once")
    Set version = ..Version()
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).Warning($Parameter(fixture, "Object"), uid, , .warning), "raise: the shape serves the warning")
    Do $$$AssertEquals(warning.issueUid, issue.uid, "raise: and serves the recorded issueUid")

    // Other kind: no issue for the record of the other kind or for the withdrawn warning, and neither is written.
    Set other = ..Row(otherUid), withdrawn = ..Row(withdrawnUid)
    Do $$$AssertEquals(other.issueUid _ "|" _ other.listedAt, "|", "other kind: the record of the other kind has no issue and is not listed")
    Do $$$AssertEquals(withdrawn.issueUid _ "|" _ withdrawn.listedAt, "|", "other kind: nor has the withdrawn warning")
    Do $$$AssertEquals(other.lastUpdatedTime, otherBefore, "other kind: the other kind's record was not written")
    Do $$$AssertEquals(withdrawn.lastUpdatedTime, withdrawnBefore, "other kind: nor was the withdrawn warning")

    // Not ended yet: a reconcile while the analysis has not ended lists nothing.
    Set before = ..LatestStatus()
    Set outcome = ..Reconcile()
    Set after = ..LatestStatus()
    Do $$$AssertEquals(outcome.Outcome, "applied", "not ended: the reconcile is applied")
    If (before '= "completed") && (after '= "completed") {
        Do $$$AssertEquals(..Row(uid).listedAt, "", "not ended: while the analysis is " _ after _ " the record is not listed")
        Do $$$AssertEquals(..Version(), version, "not ended: and the state version did not move")
    } Else {
        Do $$$LogMessage("not ended: the analysis had ended already (" _ before _ ", " _ after _ "), so the check was skipped")
    }

    // Analysis runs: the product runs the analysis item, then its minute task ends it.
    Set status = ""
    For waited = 0:..#PollEvery:..#PollUntil {
        Set status = ..LatestStatus()
        If status = "completed" Quit
        Hang ..#PollEvery
    }
    Do $$$LogMessage("the analysis was " _ status _ " after " _ waited _ " seconds of polling from the reconcile that started it, counted in polls")
    Do $$$AssertEquals(status, "completed", "analysis runs: the analysis ends completed")
    Set analysis = ..Analyses().%Get(0)
    Do $$$AssertTrue($Length(analysis.text) > 0, "analysis runs: it holds the root cause text")
    Do $$$AssertTrue($Length(analysis.text) <= 512, "analysis runs: of at most 512 characters: " _ $Length(analysis.text))
    // The test kind's text is longer than 512 characters, so it is cut at the last whole word before 512 and ends in the ellipsis.
    Do $$$AssertTrue($Length(analysis.text) > 480, "analysis runs: cut to 512, not shorter: " _ $Length(analysis.text))
    Do $$$AssertEquals($Extract(analysis.text, $Length(analysis.text)), $Char(8230), "analysis runs: and ends in the ellipsis")
    Do $$$AssertTrue(analysis.text [ "UTC", "analysis runs: which says that an instant is in UTC")
    Do $$$AssertTrue(analysis.text [ "zz-test_20261211T0900Z", "analysis runs: and holds the record's subject")
    Do $$$AssertEquals(analysis.workflowId, "", "analysis runs: it has no workflow")
    Do $$$AssertEquals(..Scenarios(), scenarios, "analysis runs: and no action scenario was made")
    Do $$$AssertEquals(..Issues().%Get(0).status, "open", "analysis runs: the issue is still open")
    Do $$$AssertEquals(analysis.severity, 3, "analysis runs: the analysis has the issue's severity")

    // Listed: the record is confirmed first (a confirmed record counts like an open one), then the next reconcile lists it and
    // moves the state version once.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf($Parameter(fixture, "Object")), uid, {"state":"confirmed"}), "listed: the warning is confirmed")
    Set version = ..Version()
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "listed: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "listed: with changed 1")
    Set listedAt = ..Row(uid).listedAt
    Do $$$AssertTrue(..IsInstant(listedAt), "listed: listedAt is an instant: " _ listedAt)
    Do $$$AssertEquals(..Version(), version + 1, "listed: the state version moved once")
    Do $$$AssertEquals(..Issues().%Get(0).status, "open", "listed: the issue of the confirmed warning is still open")
    Do $$$AssertEquals(..Row(uid).state, "confirmed", "listed: and the record is confirmed")

    // Again: nothing is written.
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "again: with changed 0")
    Do $$$AssertEquals(..Issues().%Size(), 1, "again: there is still one issue")
    Do $$$AssertEquals(..Analyses().%Size(), 1, "again: and one analysis")
    Do $$$AssertEquals(..Row(uid).listedAt, listedAt, "again: listedAt is as it was")
    Do $$$AssertEquals(..Version(), version + 1, "again: and the state version did not move")

    // Listed while open: the warning is open again with no listedAt, its analysis has ended, and the next reconcile lists it.
    Do $$$AssertStatusOK($ClassMethod(fixture, "Unlist", uid, "open"), "open: the warning is open and not listed")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "open: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "open: with changed 1")
    Do $$$AssertTrue(..IsInstant(..Row(uid).listedAt), "open: the open warning is listed: " _ ..Row(uid).listedAt)
    Do $$$AssertEquals(..Version(), version + 2, "open: the state version moved once more")
    Do $$$AssertEquals(..Analyses().%Size(), 1, "open: with no second analysis")
}

Method TestAnIssueAnalyzedAlreadyIsNotAnalyzedAgain()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "the first reconcile is applied")
    Set issueUid = ..Row(uid).issueUid
    Do $$$AssertNotEquals(issueUid, "", "the record holds its issue")
    Do $$$AssertEquals(..Analyses().%Size(), 1, "the issue has one analysis")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf($Parameter(fixture, "Object")), uid, {"issueUid":""}), "the record's issue is cleared")
    Do $$$AssertEquals(..Row(uid).issueUid, "", "it holds none")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "the next reconcile is applied")
    Do $$$AssertEquals(..Issues().%Size(), 1, "the KPI still has one issue")
    Do $$$AssertEquals(..Analyses().%Size(), 1, "and it still has one analysis")
    Do $$$AssertEquals(..Row(uid).issueUid, issueUid, "the issue is recorded again")
}

Method TestAProductErrorFailsTheReconcileAndRecordsNothing()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    // A kind that failed in an earlier run of the change item's job warns once in 600 seconds: a started job warns at once.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName")), "the change item starts, with no memory of an earlier warning")
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Set cubeClass = ##class(%DeepSee.Utils).%GetCubeClass("OcuHumidPeriodHeads")
    Set table = $Translate(cubeClass, ".", "_") _ ".Listing"
    Set version = ..Version()
    Set outcome = ""
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Try {
        Set revoked = ##class(%SQL.Statement).%ExecDirect(, "REVOKE SELECT ON " _ table _ " FROM " _ user)
        Do $$$AssertTrue(revoked.%SQLCODE >= 0, "the grant on the listing is revoked")
        Set outcome = ..Reconcile()
    } Catch exception {
        Do $$$AssertFailure("the product error test raised " _ exception.DisplayString())
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Cubes).GrantListing(cubeClass), "the grant on the listing is given again")
    Do $$$AssertTrue($SYSTEM.SQL.Security.CheckPrivilege(user, 1, table, "s"), "the service account may select from the listing again")
    If '$IsObject(outcome) Quit
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile failed")
    Do $$$AssertTrue(..ErrorsLogged(mark, "OcuDocket coded error") >= 1, "and its error went to the event log")
    Do $$$AssertEquals(..Row(uid).issueUid, "", "no issue was recorded")
    Do $$$AssertEquals(..Version(), version, "and the state version did not move")
}

Method TestAnIssueOfAnImpactedTypeThatIsNoHeadObjectIsRefusedByTheAnalysis()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Set kpiName = $Parameter(fixture, "KpiName")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    // The issue is raised without the reconcile, so that no analysis starts before its impacted type is changed.
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(kpiName), "the product raises the issue")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).IssueOf(kpiName, $Parameter(fixture, "Object"), uid, .issueUid, .analyzed), "the issue is found")
    Do $$$AssertNotEquals(issueUid, "", "the KPI has an issue for the warning")
    Do $$$AssertEquals(analyzed, 0, "which has no analysis")
    If issueUid = "" Quit
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetImpactedType", issueUid, "OcuZzNotAHead"), "the issue's impacted type is changed to a type no head object has")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Analyze(issueUid), "the product starts the analysis")
    Set refused = 0
    For waited = 0:..#PollEvery:60 {
        Set refused = ..ErrorsLogged(mark, "is not a loaded head object")
        If refused Quit
        Hang ..#PollEvery
    }
    Do $$$LogMessage("the analysis item refused the issue after " _ waited _ " seconds of polling")
    Do $$$AssertTrue(refused >= 1, "the analysis item refused the issue, and the refusal went to the event log")
    Set analyses = ..Analyses(issueUid)
    Do $$$AssertEquals(analyses.%Size(), 1, "the issue has its one analysis")
    Do $$$AssertEquals(analyses.%Get(0).text, "", "which holds no root cause text")
}

Method TestTheTimerIsPausedWhileTheFixtureIsLoaded()
{
    If '..Guard() Quit
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.IssueKpiFixture).Paused() >= 1, "the fixture holds a pause of the reconciler")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")), "so the timer does not run while the class writes open records and counts analyses")
}

Method TestAnIssueWhoseRecordCannotBeReadIsRefusedByTheAnalysis()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Set kpiName = $Parameter(fixture, "KpiName")
    Set missing = "zz-test-warning__zz-missing"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    // The issue is raised without the reconcile, so that no analysis starts before its impacted record is changed.
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(kpiName), "the product raises the issue")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).IssueOf(kpiName, $Parameter(fixture, "Object"), uid, .issueUid, .analyzed), "the issue is found")
    Do $$$AssertNotEquals(issueUid, "", "the KPI has an issue for the warning")
    Do $$$AssertEquals(analyzed, 0, "which has no analysis")
    If issueUid = "" Quit
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetImpactedRecord", issueUid, missing), "the issue's impacted record is changed to an id no record has")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set message = $Replace($Replace($Parameter("OcuDocket.Product.Analysis", "NoRecordMessage"), "{record}", missing), "{type}", $Parameter(fixture, "Object"))
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Analyze(issueUid), "the product starts the analysis")
    Set refused = 0
    For waited = 0:..#PollEvery:60 {
        Set refused = ..ErrorsLogged(mark, message)
        If refused Quit
        Hang ..#PollEvery
    }
    Do $$$LogMessage("the analysis item refused the issue after " _ waited _ " seconds of polling")
    Do $$$AssertTrue(refused >= 1, "the analysis item refused the issue, and the refusal went to the event log: " _ message)
    Set analyses = ..Analyses(issueUid)
    Do $$$AssertEquals(analyses.%Size(), 1, "the issue has its one analysis")
    Do $$$AssertEquals(analyses.%Get(0).text, "", "which holds no root cause text")
}

/// [Harvest DW-237] A reconcile over a confirmed record with no listedAt and no issue gives it its issue: the waiting rule reads
/// confirmed rows in StartAnalyses (the source pin of ReconcileRulesTest would not see a regression hidden in a helper). Only the
/// DW-174 path leaves a confirmed record unlisted; the test stores one directly. The raise is recorded (changed 1, the state
/// version moves once), the record stays confirmed and the raise does not list it, and a second reconcile adds no second issue
/// and no second analysis.
Method TestAReconcileGivesAConfirmedRecordWithNoListedAtItsIssue()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid, $Parameter(fixture, "Kind"), "confirmed"), "a confirmed warning is stored")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.issueUid _ "|" _ row.listedAt, "confirmed||", "it is confirmed, holds no issue and is not listed")
    Do $$$AssertEquals(..Issues().%Size(), 0, "the KPI has no issue yet")
    Set version = ..Version()
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "with changed 1, for the issue it recorded")
    Set issues = ..Issues()
    Do $$$AssertEquals(issues.%Size(), 1, "the KPI has exactly one issue")
    Set issue = issues.%Get(0)
    Do $$$AssertEquals(issue.record, uid, "its impacted record is the confirmed warning")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.issueUid, issue.uid, "the record holds the issue's uid")
    Do $$$AssertEquals(row.state, "confirmed", "and is still confirmed")
    Do $$$AssertEquals(row.listedAt, "", "and the raise does not list it")
    Do $$$AssertEquals(..Version(), version + 1, "the state version moved once")
    Do $$$AssertEquals(..Analyses().%Size(), 1, "the issue has its analysis")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: the reconcile is applied")
    Do $$$AssertEquals(..Issues().%Size(), 1, "again: there is still one issue")
    Do $$$AssertEquals(..Analyses().%Size(), 1, "again: and one analysis")
}

/// [Owner U-73] The 120-second window compares the head record's recordCreatedTime with Clock.Now(): both are UTC with no offset
/// on the instance. The record is stored through the data API; its recordCreatedTime is read the way Reconcile.Records reads it
/// (the first 19 characters as an instant) and compared with the clock's instant taken before and after the write. The instance's
/// own time zone offset is 0, so its local time is UTC too: the comparison alone cannot tell a product time written in UTC from
/// one written in local time there, and the zone assertion pins that the two are the same. Shifting the clock by an hour (its
/// test offset of 3600 seconds) is red. The test sets nothing and leaves nothing behind but the record, which Reset removes.
Method TestTheRecordCreatedTimeAndTheClockAreBothUtcWithNoOffset()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid")
    Do $$$AssertEquals($ZTimeZone, 0, "the instance has no time zone offset (minutes west of UTC)")
    Do $$$AssertNotTrue($Data(^OcuDocket.Clock("testOffset")), "no test offset is set on the clock")
    Set before = ##class(OcuDocket.Core.Clock).Now()
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the warning is stored")
    Set after = ##class(OcuDocket.Core.Clock).Now()
    Set stored = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow($Parameter(fixture, "Object"), "recordCreatedTime", uid)
    Do $$$AssertEquals(stored.found, 1, "the record is read back: " _ stored.message)
    Set created = $Translate($Extract(stored.recordCreatedTime, 1, 19), " ", "T") _ "Z"
    Do $$$AssertTrue(..IsInstant(created), "recordCreatedTime reads as an instant: " _ stored.recordCreatedTime)
    // Seconds from the clock before the write to the created time, and from the created time to the clock after it: both within
    // a minute of 0 (the write takes a second or two). An hour either way is 3600.
    Set sinceBefore = ##class(OcuDocket.Flow.Reconcile).Elapsed(before, created)
    Set untilAfter = ##class(OcuDocket.Flow.Reconcile).Elapsed(created, after)
    Do $$$AssertTrue((sinceBefore > -60) && (sinceBefore < 60), "recordCreatedTime is within a minute of the clock before the write (" _ sinceBefore _ " s): " _ created _ " against " _ before)
    Do $$$AssertTrue((untilAfter > -60) && (untilAfter < 60), "and within a minute of the clock after the write (" _ untilAfter _ " s): " _ created _ " against " _ after)
}

/// (Story 32.1, DW-673) The product's own close of a listed warning's issue, as no longer valid, made as ReraiseTest.Force makes it
/// (the record kept from the KPI for one kpiissues call, then open again with its listedAt): the next reconcile raises the same issue
/// again with no analysis to end (a warning's analysis has no task and has completed), the record stays open and listed as it was,
/// the state version does not move, and one warning names try 1 of 3 with 0 analyses ended; once the new analysis has completed, a
/// reconcile leaves the record open and listed, not failed, with the one issue. A job's analysis has the same shape (no task,
/// AD-19), on the head object of the decisions that ReraiseTest forces.
Method TestAListedWarningWhoseIssueTheProductClosedIsRaisedAgain()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = $Parameter(fixture, "Uid"), issues = "OcuDocket.Product.Issues"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertEquals(..Reconcile().Outcome, "applied", "raise: the reconcile is applied")
    Set issue = ..Row(uid).issueUid
    If '$$$AssertTrue(issue '= "", "raise: the record holds its issue") Quit
    Do $$$AssertEquals(..WaitEnded(issue), "completed", "the analysis ends completed")
    Do $$$AssertEquals(..Reconcile().Outcome, "applied", "listing: the reconcile is applied")
    Set listedAt = ..Row(uid).listedAt
    If '$$$AssertTrue(..IsInstant(listedAt), "the warning is listed: " _ listedAt) Quit
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", uid, "settled"), "the record is kept from the KPI")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built without it")
    Do $$$AssertStatusOK($ClassMethod(issues, "Raise", $Parameter(fixture, "KpiName")), "the product works the KPI's issues")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", uid, "open"), "the record is open again, and still listed")
    If '$$$AssertTrue($ClassMethod(issues, "ClosedByProduct", issue), "the product closed the issue as no longer valid") Quit
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark(), version = ..Version()
    Do $$$AssertEquals(..Reconcile().Outcome, "applied", "the reconcile that raises it again is applied")
    Do $$$AssertEquals($ClassMethod(issues, "Analyses", issue), 2, "the same issue is analyzed again")
    Do $$$AssertNotTrue($ClassMethod(issues, "StatusOf", issue) = $Parameter(issues, "Closed"), "the issue no longer reads closed")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.issueUid _ "|" _ row.listedAt, "open|" _ issue _ "|" _ listedAt, "the warning is open and listed as it was, with the same issue")
    Do $$$AssertEquals(..Version(), version, "no state version moved")
    Set raised = "The product closed the issue " _ issue _ " of the open record " _ uid _ " as no longer valid, with no press. The reconcile raised it again (try 1 of 3). Analyses left waiting and ended: 0."
    Do $$$AssertEquals(..ErrorsLogged(mark, raised, 3), 1, "one warning names try 1 of 3, with no analysis to end")
    Do $$$AssertEquals(..WaitEnded(issue), "completed", "the new analysis ends completed")
    Do $$$AssertEquals(..Reconcile().Outcome, "applied", "the reconcile after it is applied")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.listedAt, "open|" _ listedAt, "the warning is still open and listed, not failed")
    Do $$$AssertEquals(..Issues().%Size(), 1, "the KPI still has one issue")
}

}
