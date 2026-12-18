/// Pins the rows read (OcuDocket.Flow.Lists.Rows) on a stack: the rows of a test decision and a test job are worked now by the rules
/// core, which reads the manifest's tables and the readings back through Lists.TableRows in the same process. The test plug-ins are
/// planted after the records are written (a process that loaded the Python package before the plant refuses bridge calls while the
/// files exist), and the rows are read in a job that starts after the plant (the pattern of Test.Rules.BridgeTest.Worker). It
/// asserts the total first, the main number equal to the money at risk, the left-out row last with its note, the as-of date,
/// not-found for a subject the plug-in no longer returns, for a kind of an absent feature and for a state that has no rows, and
/// internal when the plug-in breaks its interface. The plug-in files are removed after each test and after the class. STACK ONLY,
/// NEVER A DEVELOPMENT SLOT.
Class OcuDocket.Test.Flow.ListsRowsTest Extends OcuDocket.Test.Api.ListsCase
{

Method OnAfterAllTests() As %Status
{
    Set sc = $ClassMethod(..#Candidates, "Unplant")
    Quit $$$ADDSC(sc, ##super())
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $ClassMethod(..#Candidates, "Unplant")
    Quit $$$ADDSC(sc, ##super(testname))
}

/// The job: the rows of each case (a JSON list of {uid, group}), read as the area reads them, with the answer in the node: its status, its code and its
/// JSON. The context is the one the router loads. It always reports done.
ClassMethod Worker(node As %String, casesJson As %String)
{
    Try {
        $$$ThrowOnError(##class(OcuDocket.Core.Context).Load(.context))
        Set iterator = [].%FromJSON(casesJson).%GetIterator()
        While iterator.%GetNext(.key, .case) {
            Set sc = ##class(OcuDocket.Flow.Lists).Rows(case.uid, case.group, context, .rows)
            Set @node@(key, "ok") = $$$ISOK(sc)
            Set @node@(key, "code") = ##class(OcuDocket.Api.CodedError).CodeOf(sc)
            Set @node@(key, "text") = $System.Status.GetErrorText(sc)
            Set @node@(key, "json") = $Select($IsObject(rows): rows.%ToJSON(), 1: "")
        }
    } Catch exception {
        Set @node@("error") = exception.DisplayString()
    }
    Set @node@("done") = 1
}

/// Plants the test plug-ins, runs the rows of the cases in a new job, takes the plug-ins away (a removal or a recycle of the web
/// jobs that fails is thrown) and answers the node's text of each.
/// The cases are {uid, group}; the answer is {ok, code, rows} for each, in order. The decision plug-in also returns the extra
/// subjects (comma-separated text), so that a record of one of them is a subject the plug-in still returns.
ClassMethod RowsOf(cases As %DynamicArray, subjects As %String = "") As %DynamicArray
{
    Set tag = $Job _ "-" _ $Increment(^||OcuDocketListsRows)
    Set node = $Name(^IRIS.Temp.OcuDocketListsRows(tag))
    Kill @node
    $$$ThrowOnError($ClassMethod("OcuDocket.Test.Product.CandidateKpiFixture", "Plant", subjects))
    Job ##class(OcuDocket.Test.Flow.ListsRowsTest).Worker(node, cases.%ToJSON())
    Set done = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 120)
    Set unplanted = $ClassMethod("OcuDocket.Test.Product.CandidateKpiFixture", "Unplant")
    Set found = []
    If 'done || $Data(@node@("error")) {
        Set failure = $Select(done: $Get(@node@("error")), 1: "the job did not report in 120 seconds")
        Kill @node
        Throw ##class(%Exception.General).%New("OcuDocket.Test.Flow.ListsRowsTest", 5001, , failure)
    }
    If $$$ISERR(unplanted) {
        Kill @node
        Throw ##class(%Exception.StatusException).CreateFromStatus(unplanted)
    }
    For key = 0:1:(cases.%Size() - 1) {
        Do found.%Push({"ok": (@node@(key, "ok")), "code": (@node@(key, "code")), "text": (@node@(key, "text")), "rows": (@node@(key, "json"))})
    }
    Kill @node
    Quit found
}

Method TestTheRowsOfADecisionAreWorkedNowWithTheTotalFirstAndTheLeftOutRowLast()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "Kind")
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", kind _ "__all", kind, "open", $ClassMethod(..#Candidates, "DecisionItem"), "kinds", 1, ..#ListedAt))
    Set answer = ..RowsOf([{"uid": (kind _ "__all"), "group": "kinds"}]).%Get(0)
    Do $$$AssertTrue(answer.ok, "the rows are read: " _ answer.text)
    Set rows = {}.%FromJSON(answer.rows)
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", rows), "asOf,asOfText,columns,rows", "the keys of the contract's Rows")
    Do $$$AssertEquals(rows.asOf _ "|" _ rows.asOfText, "2026-12-11|Friday, December 11, 2026", "with the as-of date and its text")
    Do $$$AssertEquals(rows.columns.%Get(0) _ "|" _ rows.columns.%Get(1), "Part|Value", "the columns are the kind's words")
    Set kinds = ""
    Set iterator = rows.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set kinds = kinds _ $Select(kinds = "": "", 1: ",") _ row.kind
    }
    Do $$$AssertEquals(kinds, "total,row,left-out", "the total row first and the left-out row last")
    Do $$$AssertEquals(rows.rows.%Get(0).cells.%Get(1).value, $ClassMethod(..#Candidates, "DecisionItem").moneyAtRisk, "the total is the decision's money at risk, the main number")
    Set left = rows.rows.%Get(2)
    Do $$$AssertEquals(left.note, "Left out", "the left-out row carries its note")
    Do $$$AssertEquals(rows.rows.%Get(1).changedBy.%Get(0), "cancel", "a row names the option that changes it")
    Do $$$AssertEquals(left.changedBy.%Size(), 0, "and the left-out row none")
}

Method TestTheRowsOfAJobAreWorkedNowAndAConfirmedJobHasThemToo()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "JobKind")
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", kind _ "__all", kind, "confirmed", $ClassMethod(..#Candidates, "JobItem"), "jobs", 1, ..#ListedAt))
    Set answer = ..RowsOf([{"uid": (kind _ "__all"), "group": "jobs"}]).%Get(0)
    Do $$$AssertTrue(answer.ok, "the rows of a confirmed job are read: " _ answer.text)
    Set rows = {}.%FromJSON(answer.rows)
    Do $$$AssertEquals(rows.rows.%Get(0).kind _ "|" _ rows.rows.%Get(0).cells.%Get(0).value, "total|" _ $ClassMethod(..#Candidates, "JobItem").amount, "the total first, the job's amount")
    Set last = rows.rows.%Get(rows.rows.%Size() - 1)
    Do $$$AssertEquals(last.kind _ "|" _ last.note, "left-out|Left out", "the left-out row last, marked, with its note")
}

Method TestASubjectThePlugInNoLongerReturnsAStateWithNoRowsAnotherGroupAndAnUnknownUidAreNotFound()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "Kind")
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    For subject = "all", "gone", "settled", "failed" {
        $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", kind _ "__" _ subject, kind, $Case(subject, "settled": "settled", "failed": "failed", : "open"), item, "kinds", 1, ..#ListedAt, $Select(subject = "failed": "action", 1: "")))
    }
    Set cases = [{"uid": (kind _ "__gone"), "group": "kinds"}, {"uid": (kind _ "__settled"), "group": "kinds"}, {"uid": (kind _ "__failed"), "group": "kinds"}, {"uid": (kind _ "__all"), "group": "jobs"}, {"uid": (kind _ "__nobody"), "group": "kinds"}]
    Set found = ..RowsOf(cases)
    For place = 0:1:(cases.%Size() - 1) {
        Do $$$AssertEquals(found.%Get(place).ok _ "|" _ found.%Get(place).code, "0|not-found", cases.%Get(place).uid _ " (" _ cases.%Get(place).group _ ") has no rows")
    }
}

Method TestAPlugInThatBreaksItsInterfaceMakesTheRowsInternalNotNotFound()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "Kind")
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", kind _ "__all", kind, "open", $ClassMethod(..#Candidates, "DecisionItem"), "kinds", 1, ..#ListedAt))
    Set answer = ..RowsOf([{"uid": (kind _ "__all"), "group": "kinds"}], "all").%Get(0)
    Do $$$AssertEquals(answer.ok _ "|" _ answer.code, "0|internal", "a plug-in that returns the subject all twice is a failure of the rules core, answered internal: " _ answer.text)
}

Method TestAnUnlistedWithdrawnOrAbsentKindDecisionAndARecordOfTheOtherGroupHaveNoRowsWhileThePlugInStillReturnsTheirSubject()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "Kind")
    Set jobKind = $Parameter(..#Candidates, "JobKind")
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    For subject = "all", "unlisted", "withdrawn" {
        $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", kind _ "__" _ subject, kind, $Select(subject = "withdrawn": "withdrawn", 1: "open"), item, "kinds", 1, $Select(subject = "unlisted": "", 1: ..#ListedAt)))
    }
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", jobKind _ "__all", jobKind, "open", $ClassMethod(..#Candidates, "JobItem"), "jobs", 1, ..#ListedAt))
    Set cases = [{"uid": (kind _ "__all"), "group": "kinds"}, {"uid": (kind _ "__unlisted"), "group": "kinds"}, {"uid": (kind _ "__withdrawn"), "group": "kinds"}, {"uid": (jobKind _ "__all"), "group": "kinds"}, {"uid": (kind _ "__all"), "group": "jobs"}, {"uid": (jobKind _ "__all"), "group": "jobs"}]
    Set found = ..RowsOf(cases, "unlisted,withdrawn")
    Do $$$AssertTrue(found.%Get(0).ok, "the listed open decision has its rows: " _ found.%Get(0).text)
    Do $$$AssertTrue(found.%Get(5).ok, "the open job has its rows: " _ found.%Get(5).text)
    For place = 1:1:4 {
        Do $$$AssertEquals(found.%Get(place).ok _ "|" _ found.%Get(place).code, "0|not-found", cases.%Get(place).uid _ " (" _ cases.%Get(place).group _ ") has no rows")
    }
    Do ..Features(0)
    Set absent = ..RowsOf([{"uid": (kind _ "__all"), "group": "kinds"}]).%Get(0)
    Do $$$AssertEquals(absent.ok _ "|" _ absent.code, "0|not-found", "a decision of a kind whose feature is absent has no rows")
}

Method TestASettledOrFailedDecisionAndAFailedJobHaveNoRowsWhileThePlugInStillReturnsTheirSubject()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "Kind")
    Set jobKind = $Parameter(..#Candidates, "JobKind")
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    For subject = "all", "settled", "failed" {
        $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", kind _ "__" _ subject, kind, $Case(subject, "settled": "settled", "failed": "failed", : "open"), item, "kinds", 1, ..#ListedAt, $Select(subject = "failed": "action", 1: "")))
    }
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", jobKind _ "__all", jobKind, "failed", $ClassMethod(..#Candidates, "JobItem"), "jobs", 1, ..#ListedAt, "action"))
    Set cases = [{"uid": (kind _ "__all"), "group": "kinds"}, {"uid": (kind _ "__settled"), "group": "kinds"}, {"uid": (kind _ "__failed"), "group": "kinds"}, {"uid": (jobKind _ "__all"), "group": "jobs"}]
    Set found = ..RowsOf(cases, "settled,failed")
    Do $$$AssertTrue(found.%Get(0).ok, "the open decision has its rows (its subject is returned): " _ found.%Get(0).text)
    For place = 1:1:3 {
        Do $$$AssertEquals(found.%Get(place).ok _ "|" _ found.%Get(place).code, "0|not-found", cases.%Get(place).uid _ " has no rows in its state")
    }
}

}
