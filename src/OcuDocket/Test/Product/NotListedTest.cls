/// Pins the text of IssueKpiFixture.NotListed, the error the fixture answers when the recorded storm warning is not listed (the
/// humidity task script prints it in its FAIL line): the sentence that names the record and why, then one line, Diagnosis: the
/// record's state and cause, its issue's uid and status, and the issue's latest analysis. The tests: (1) a failed record of cause
/// product with a closed issue and one failed analysis names all of them, the issue is found by its impactedObjectId when the
/// record names none, and an issue the record names that the product does not hold is named not held; (2) a record with no issue
/// says there is no issue and no analysis; (3) an empty uid keeps "(no record)" and says there is no record; (4) an error inside
/// Diagnosis gives the line that says the diagnosis could not be read, and raises nothing. The first three are an error status.
/// The records are of a kind no KPI has (zz-not-listed) and the issues are of a trigger no KPI has (Trigger), so the product's
/// minute task leaves them alone, and each test removes what it made. STACK ONLY, NEVER A DEVELOPMENT SLOT: the class loads
/// IssueKpiFixture (it switches step 1 on and pauses the reconciler) and unloads it when it ends, as IssueKpiTest does.
Class OcuDocket.Test.Product.NotListedTest Extends %UnitTest.TestCase
{

/// The kind of the test records, which no KPI has.
Parameter Kind = "zz-not-listed";

/// The trigger of the test issues, which no KPI has.
Parameter Trigger = "OcuZzNotListedTrigger";

/// The uids of the test records and the issue.
Parameter FirstUid = "zz-test-notlisted__first";

Parameter SecondUid = "zz-test-notlisted__second";

Parameter IssueUid = "zz-test-notlisted-issue";

/// The uid of an issue the product does not hold, which the first record names in test 1.
Parameter GoneUid = "zz-test-notlisted-gone";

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
    Do ..Clean()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ..Clean()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ..Clean()
    Quit $$$OK
}

/// Removes the test issues and the two test records.
ClassMethod Clean()
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#Trigger)
    For uid = ..#FirstUid, ..#SecondUid {
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod"), uid)
    }
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The error text of the status.
ClassMethod TextOf(sc As %Status) As %String
{
    Quit $System.Status.GetErrorText(sc)
}

Method TestAFailedRecordWithAnIssueAndAnAnalysisIsNamedInTheError()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", ..#FirstUid, ..#Kind, "failed"), "a failed record is written")
    Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data.OcuHumidPeriod SET cause = ?, issueUid = ? WHERE uid = ?", "product", ..#IssueUid, ..#FirstUid)
    Do $$$AssertTrue((update.%SQLCODE = 0) && (update.%ROWCOUNT = 1), "the cause and the issue are set on the one record")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, ..#IssueUid, ..#FirstUid, "closed"), "a closed issue is made for it")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", ..#IssueUid, 1, "failed"), "one failed analysis is made for the issue")
    Set sc = $ClassMethod(fixture, "NotListed", ..#FirstUid, "failed")
    Do $$$AssertStatusNotOK(sc, "the answer is an error")
    Set text = ..TextOf(sc)
    Do $$$AssertTrue(text [ ("The recorded storm warning " _ ..#FirstUid _ " is failed, so the instance is not in the state of a step 1 install."), "the sentence is kept")
    Do $$$AssertTrue(text [ "state failed", "the record's state is named")
    Do $$$AssertTrue(text [ "cause product", "the record's cause is named")
    Do $$$AssertTrue(text [ ("issue " _ ..#IssueUid _ " closed"), "the issue's uid and status are named")
    Do $$$AssertTrue(text [ "latest analysis 1 failed", "the latest analysis's sequence and status are named")
    Do $$$AssertEquals($Length(text, $Char(10)), 1, "the text is one line")
    Set unlink = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data.OcuHumidPeriod SET issueUid = ? WHERE uid = ?", "", ..#FirstUid)
    Do $$$AssertTrue((unlink.%SQLCODE = 0) && (unlink.%ROWCOUNT = 1), "the record's link to its issue is taken away")
    Set text = ..TextOf($ClassMethod(fixture, "NotListed", ..#FirstUid, "failed"))
    Do $$$AssertTrue(text [ ("issue " _ ..#IssueUid _ " closed"), "an issue that names the record is found without the link")
    Do $$$AssertTrue(text [ "latest analysis 1 failed", "its latest analysis is named without the link")
    Set gone = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data.OcuHumidPeriod SET issueUid = ? WHERE uid = ?", ..#GoneUid, ..#FirstUid)
    Do $$$AssertTrue((gone.%SQLCODE = 0) && (gone.%ROWCOUNT = 1), "the record names an issue the product does not hold")
    Set text = ..TextOf($ClassMethod(fixture, "NotListed", ..#FirstUid, "failed"))
    Do $$$AssertTrue(text [ ("issue " _ ..#GoneUid _ " not held; no analysis."), "the issue the record names is named not held, before the issue that names the record")
}

Method TestARecordWithNoIssueSaysThereIsNoIssueAndNoAnalysis()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", ..#SecondUid, ..#Kind, "failed"), "a failed record with no issue is written")
    Set sc = $ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "NotListed", ..#SecondUid, "failed")
    Do $$$AssertStatusNotOK(sc, "the answer is an error")
    Set text = ..TextOf(sc)
    Do $$$AssertTrue(text [ "state failed", "the record's state is named")
    Do $$$AssertTrue(text [ "cause none", "the record has no cause")
    Do $$$AssertTrue(text [ "no issue", "the text says there is no issue")
    Do $$$AssertTrue(text [ "no analysis", "the text says there is no analysis")
}

Method TestNoRecordKeepsTheSentenceAndSaysThereIsNoRecord()
{
    If '..Guard() Quit
    Set sc = $ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "NotListed", "", "not listed after 150 seconds")
    Do $$$AssertStatusNotOK(sc, "the answer is an error")
    Set text = ..TextOf(sc)
    Do $$$AssertTrue(text [ "The recorded storm warning (no record) is not listed after 150 seconds", "the sentence is kept, with no record")
    Do $$$AssertTrue(text [ "Record: none.", "the text says there is no record")
}

Method TestAReadThatFailsSaysTheDiagnosisCouldNotBeReadAndNeverRaises()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    // No uid is passed: its first use inside Diagnosis's Try raises <UNDEFINED>, which the Catch turns into the one line.
    Set text = $ClassMethod(fixture, "Diagnosis")
    Do $$$AssertEquals(text, "Record: the diagnosis could not be read.", "a read that fails says the diagnosis could not be read, and raises nothing")
    Do $$$AssertEquals($ClassMethod(fixture, "Diagnosis", ""), "Record: none.", "an empty uid is not a failed read: it says there is no record")
}

}
