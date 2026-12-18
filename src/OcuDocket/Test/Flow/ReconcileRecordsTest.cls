/// Pins the rows each of the four conditions of Reconcile.Records selects (open, unlisted, listed, closing) on both head tables,
/// OcuCandidate and OcuHumidPeriod, through the probe that opens the private read: a swap of two statements, or a condition that
/// moves a row, changes the answer. It also pins the refusal of an unknown object and an unknown condition. The records and the
/// issues are written by the data API and by SQL under a trigger no KPI has, and removed after each test. The reconciler is
/// paused while the class runs. STACK ONLY, NEVER A DEVELOPMENT SLOT: LoadHeads switches the steps on and writes the setting.
Class OcuDocket.Test.Flow.ReconcileRecordsTest Extends %UnitTest.TestCase
{

Parameter Candidates = "OcuDocket.Test.Product.CandidateKpiFixture";

Parameter Humid = "OcuDocket.Test.Product.IssueKpiFixture";

Parameter Probe = "OcuDocket.Test.Flow.ReconcileRecordsProbe";

/// The kind of the records, and the trigger of the issues (no KPI has this name), which is also the KPI name the closing
/// condition is asked with.
Parameter Kind = "zz-test-records";

Parameter Trigger = "OcuZzRecordsTrigger";

Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).PauseReconciler()
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Candidates, "LoadHeads")
    If $$$ISERR(sc) {
        Do $ClassMethod(..#Candidates, "UnloadHeads")
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
        Quit sc
    }
    Do ..Clean()
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready Do ..Clean()
    Do $ClassMethod(..#Candidates, "UnloadHeads")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

ClassMethod Clean()
{
    Do $ClassMethod(..#Humid, "RemoveIssues", ..#Trigger)
    Do $ClassMethod(..#Humid, "PurgeRecords")
    Do $ClassMethod(..#Candidates, "PurgeRecords")
}

/// Writes the rows of one head table (uids <prefix>a to <prefix>l): a open and unlisted; b confirmed, unlisted; c open with an
/// issue; d confirmed with an issue; e open, listed, with an issue; f settled; g withdrawn with an open issue; h failed by the
/// product with no issueUid, its issue held under the KPI name; i withdrawn with a closed issue; j failed by another cause, with
/// an open issue; k failed by the product with no issueUid, its issue under the KPI name closed; l failed by the product with no
/// issueUid, the open issue under the KPI name for its uid being one of the other head object. fixture makes the issues of the
/// object, other those of the other head object.
ClassMethod Rows(object As %String, fixture As %String, other As %String)
{
    Set states = $ListBuild("open", "confirmed", "open", "confirmed", "open", "settled", "withdrawn", "failed", "withdrawn", "failed", "failed", "failed")
    For position = 1:1:12 {
        Set letter = $Char(96 + position), uid = ..#Kind _ "__zz-test_" _ object _ letter
        Set record = {"uid": (uid), "kind": (..#Kind), "subject": ("zz-test_" _ object _ letter), "state": ($List(states, position))}
        If object = "OcuCandidate" Do record.%Set("detail", "x")
        If object = "OcuHumidPeriod" Do record.%Set("source", "zz-test"), record.%Set("start", "2026-12-11T09:00:00Z"), record.%Set("hours", 12), record.%Set("highest", 93), record.%Set("dataTime", "2026-12-11T05:30:00Z")
        If "cdegij" [ letter Do record.%Set("issueUid", "zz-issue-" _ object _ letter)
        If letter = "e" Do record.%Set("listedAt", "2026-12-11T10:00:00Z")
        If "hjkl" [ letter Do record.%Set("cause", $Select(letter = "j": "other", 1: "product"))
        $$$ThrowOnError(##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(object), record, .reply))
    }
    For letter = "g", "h", "i", "j", "k" {
        $$$ThrowOnError($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-issue-" _ object _ letter, ..#Kind _ "__zz-test_" _ object _ letter, $Select("ik" [ letter: "closed", 1: "open")))
    }
    $$$ThrowOnError($ClassMethod(other, "AddIssue", ..#Trigger, "zz-issue-" _ object _ "l", ..#Kind _ "__zz-test_" _ object _ "l", "open"))
}

Method TestEachConditionSelectsItsRowsOfTheKindOnBothHeadTables()
{
    If '..Guard() Quit
    Do ..Rows("OcuCandidate", ..#Candidates, ..#Humid)
    Do ..Rows("OcuHumidPeriod", ..#Humid, ..#Candidates)
    For object = "OcuCandidate", "OcuHumidPeriod" {
        Set prefix = ..#Kind _ "__zz-test_" _ object
        Do $$$AssertEquals($ClassMethod(..#Probe, "Uids", object, ..#Kind, "open"), prefix _ "a," _ prefix _ "c," _ prefix _ "e", object _ " open: the open rows, listed or not")
        Do $$$AssertEquals($ClassMethod(..#Probe, "Uids", object, ..#Kind, "unlisted"), prefix _ "a," _ prefix _ "b", object _ " unlisted: waiting, no issueUid")
        Do $$$AssertEquals($ClassMethod(..#Probe, "Uids", object, ..#Kind, "listed"), prefix _ "c," _ prefix _ "d", object _ " listed: waiting, with an issueUid")
        Do $$$AssertEquals($ClassMethod(..#Probe, "Uids", object, ..#Kind, "closing", ..#Trigger), prefix _ "g," _ prefix _ "h", object _ " closing: withdrawn or failed by the product, issue not closed")
        Do $$$AssertEquals($ClassMethod(..#Probe, "Uids", object, "zz-test-other", "open"), "", object _ " a kind with no record reads none")
    }
}

Method TestAnObjectOrConditionWithNoStatementIsRefusedByName()
{
    Set text = $ClassMethod(..#Probe, "Uids", "OcuZzNoSuchTable", ..#Kind, "open")
    Do $$$AssertTrue(text [ "The rows of OcuZzNoSuchTable cannot be read: no statement for open.", "an unknown object is named: " _ text)
    Set text = $ClassMethod(..#Probe, "Uids", "OcuCandidate", ..#Kind, "zz")
    Do $$$AssertTrue(text [ "The rows of OcuCandidate cannot be read: no statement for zz.", "an unknown condition is named: " _ text)
}

}
