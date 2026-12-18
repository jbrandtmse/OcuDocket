/// Pins the reconcile (OcuDocket.Flow.Reconcile) on an installed instance of a stack where no issue KPI is declared (the default
/// install, step 0): it is applied, builds no candidate cube, makes no issue call, and changes nothing. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT. It runs only where an install has ended and stops at once on any other instance, before any change. While
/// the class runs, only step 0 is on (^OcuDocket.Config("steps")), whatever steps the install or an earlier test left on; the
/// recorded steps are put back when the class ends. It writes nothing else and leaves nothing behind.
Class OcuDocket.Test.Flow.ReconcileNothingDeclaredTest Extends %UnitTest.TestCase
{

/// Whether the instance's install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// Whether the install's record held the steps before the class, and the steps it held.
Property HadSteps As %Boolean [ InitialExpression = 0 ];

Property SavedSteps As %String;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = (##class(OcuDocket.Core.Config).InstallEnded() '= "")
    If '..Ready Quit $$$OK
    Set ..HadSteps = ($Data(^OcuDocket.Config("steps")) # 2)
    Set ..SavedSteps = $Get(^OcuDocket.Config("steps"))
    Set ^OcuDocket.Config("steps") = "0"
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If '..Ready Quit $$$OK
    If ..HadSteps {
        Set ^OcuDocket.Config("steps") = ..SavedSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Quit $$$OK
}

/// Stops a test that runs on an instance whose install has not ended.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance")
}

/// How many rows the table holds.
ClassMethod Rows(table As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ table)
    Do result.%Next()
    Quit +result.n
}

/// How many loaded cube declarations build over the candidates.
ClassMethod CandidateCubes() As %Integer
{
    Set count = 0
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        If +$Parameter(declaration, "OverCandidates") Set count = count + 1
    }
    Quit count
}

Method TestAReconcileWithNothingDeclaredIsAppliedAndChangesNothing()
{
    If '..Guard() Quit
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration").%Size(), 0, "no issue KPI is declared")
    Do $$$AssertEquals(..CandidateCubes(), 0, "and no cube builds over the candidates")
    Set issues = ..Rows("SC_Data.Issue"), analyses = ..Rows("SC_Core_Data_Internal.IssueAnalysis")
    Set version = ##class(OcuDocket.Store.State).ChangeNumber()
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Reconcile).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertTrue($IsObject(outcome), "an outcome came within 120 seconds")
    If '$IsObject(outcome) Quit
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile is applied: it made no product call that could fail")
    Do $$$AssertEquals(outcome.Changed, 0, "with changed 0")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), version, "the state version did not move")
    Do $$$AssertEquals(..Rows("SC_Data.Issue"), issues, "no issue was made")
    Do $$$AssertEquals(..Rows("SC_Core_Data_Internal.IssueAnalysis"), analyses, "and no analysis")
}

}
