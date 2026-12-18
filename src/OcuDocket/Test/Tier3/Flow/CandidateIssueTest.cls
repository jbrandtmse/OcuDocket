/// Pins, on an installed instance of a stack, that the product raises its issues from the KPI of a decision kind over the generated
/// head cube of OcuCandidate (step 2a): after the reconcile's builder has built OcuCandidateHeads, Issues.Raise (the call the
/// reconcile makes) leaves one issue for each open record of the test decision and none for a withdrawn one, and a second Raise
/// after an issue is closed makes no new issue for its record. The class drives the reconcile's own calls, BuildCubes and Raise,
/// as they are. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, creates the permanent custom object
/// OcuCandidate and creates and deletes product issues; every issue it deletes loses its analyses first. It runs only where an
/// install has ended and stops at once on any other instance, before any change. The install's record ^OcuDocket.Config is put
/// back and the fixture's classes are removed when the class ends.
Class OcuDocket.Test.Tier3.Flow.CandidateIssueTest Extends %UnitTest.TestCase
{

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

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
    Do $ClassMethod(..#Fixture, "Unload")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Reset"), "the KPI and the records start clean")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do $ClassMethod(..#Fixture, "Reset")
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The uid of the test decision of the subject.
ClassMethod UidOf(name As %String) As %String
{
    Quit $Parameter(..#Fixture, "Kind") _ "__zz-test_" _ name
}

/// How many issues the KPI holds, of any status.
ClassMethod Issues() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ?", $Parameter(..#Fixture, "KpiName"))
    Do result.%Next()
    Quit result.n
}

/// The uid of the KPI's issue for the record, or empty.
ClassMethod IssueOf(uid As %String) As %String
{
    Do ##class(OcuDocket.Product.Issues).IssueOf($Parameter(..#Fixture, "KpiName"), $Parameter(..#Fixture, "Object"), uid, .issueUid, .analyzed)
    Quit issueUid
}

Method TestOneIssueIsRaisedForEachOpenRecordAndNoneForAWithdrawnOneAndAClosedOneIsNotRaisedAgain()
{
    If '..Guard() Quit
    Set fixture = ..#Fixture
    Set kpi = $Parameter(fixture, "KpiName")
    Set first = ..UidOf("a"), second = ..UidOf("b"), gone = ..UidOf("w")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", first), "an open record is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", second), "a second open record is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", gone, , "withdrawn"), "a withdrawn record is stored")
    // The reconcile builds the candidate cubes, then calls Issues.Raise for the kind's KPI.
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(kpi), "the product raises the issues")
    Set one = ..IssueOf(first), two = ..IssueOf(second)
    Do $$$AssertNotEquals(one, "", "the first open record has an issue")
    Do $$$AssertNotEquals(two, "", "the second open record has an issue")
    Do $$$AssertNotEquals(one, two, "and they are two issues")
    Do $$$AssertEquals(..IssueOf(gone), "", "the withdrawn record has none")
    Do $$$AssertEquals(..Issues(), 2, "the KPI holds two issues in all")
    // Closing one issue: a second Raise makes none for its record.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Close([(one)]), "the first issue is closed")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(one), "closed", "it reads closed")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(kpi), "the product raises again")
    Do $$$AssertEquals(..Issues(), 2, "no new issue was made for the closed one")
    Do $$$AssertEquals(..IssueOf(first), one, "the record's issue is still the closed one")
    Do $$$AssertEquals(..IssueOf(gone), "", "and the withdrawn record still has none")
}

}
