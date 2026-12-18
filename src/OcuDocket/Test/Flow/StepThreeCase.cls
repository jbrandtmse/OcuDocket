/// The base of the tier 2 list tests of the step 3 decisions and jobs (ShortTodayListTest, MoveSuppliersListTest,
/// OrderShortPartsCase and with it OrderShortPartsListTest and OrderShortPartsLateTest, ChaseOverdueShipmentsCase and with it its
/// list and plan tests), not a test: the helpers they share, so that a fix lands once. It holds no test method, and its name does
/// not end in Test, so that ci/tier.sh does not run it. A class that extends it names its Kind.
///
/// The helpers are class methods, and other classes call them by the name of a list test, so their names and formal specs stay:
/// Figures reads the figures of an owner's expected file for the dataset and the as-of date of the class through the bridge,
/// StateOf and IssueOf read the state and the product's issue of the record with a uid, Records counts the records of the kind,
/// Text renders a catalog key, Pass is one recompute and the reconciles that bring the record with the uid its issue (IssuePolls
/// checks, 3 seconds apart) and then AwaitTask, which waits until the issue waits on its workflow task (TaskPolls checks), so that
/// no analysis is left waiting when the class ends, and Waits is that condition for one issue. No class below overrides one of them
/// with another formal spec.
///
/// Every test of a class below starts with the other step 3 decisions and jobs quiet: OnBeforeOneTest calls QuietFixture.QuietStepThree
/// with the steps of the class and the kinds it leaves open (its own Kind and OpenKinds, a space-separated list), which writes a
/// withdrawn record of each other uid of QuietFixture.StepThreeUids, so that a recompute raises no issue for it and starts no
/// analysis that the clean-up would leave waiting. OnAfterOneTest takes those records away. The shipping rule decision of step 2a
/// is not one of them: a class keeps it quiet itself. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps on and writes records.
Class OcuDocket.Test.Flow.StepThreeCase Extends OcuDocket.Test.Api.ShippingRuleCase [ Abstract ]
{

/// The steps that are on while a test runs.
Parameter Steps = "0 1 2a 3";

/// A class that does not assert on the stop buying decision keeps it quiet.
Parameter QuietStopBuying As BOOLEAN = 1;

/// The checks of a reconcile loop for an issue, 3 seconds apart.
Parameter IssuePolls = 20;

/// The checks, 3 seconds apart, for the kind's issue to wait on its workflow task.
Parameter TaskPolls = 40;

/// The kinds besides the class's own Kind that the class leaves open (not quiet), joined by a space.
Parameter OpenKinds = "";

/// The uids that QuietStepThree quieted for the test that runs, joined by a space.
Property Quieted As %String;

/// ShippingRuleCase's preparation of the test, then a withdrawn record of each other step 3 uid (QuietFixture.QuietStepThree). The
/// status is the first error.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ..Quieted = ""
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).QuietStepThree(..#Steps, ..#Kind _ " " _ ..#OpenKinds, .quieted)
    Set ..Quieted = $Get(quieted)
    Quit sc
}

/// Takes away the quiet records of the test, then ListsCase's own clean-up.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).UnquietAll(..Quieted)
    Set ..Quieted = ""
    Set rest = ##super(testname)
    Quit $Select($$$ISERR(sc): sc, 1: rest)
}

/// The figures of the owner's expected file for the dataset and the as-of date the class reads at, as an object of figure name to
/// value, read through the bridge.
ClassMethod Figures(owner As %String) As %DynamicObject
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Core.Config).Dataset())
    Do args.%Push(..#AsOf)
    Do args.%Push([(owner)])
    $$$ThrowOnError(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found))
    Quit found.%Get(0).figures
}

/// The catalog's text of the key.
ClassMethod Text(key As %String) As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render(key)
}

/// The state of the record with the uid, or an empty string when there is none.
ClassMethod StateOf(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT state FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The uid of the product's issue that the record with the uid holds, or an empty string.
ClassMethod IssueOf(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT issueUid FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Set issue = result.%GetData(1)
    Quit $Select(issue = $Char(0): "", 1: issue)
}

/// How many records of the kind there are.
ClassMethod Records() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuCandidate WHERE kind = ?", ..#Kind)
    Do result.%Next()
    Quit +result.n
}

/// One recompute, then the reconcile that it queued, then reconciles sent through the gate every 3 seconds until the record with the
/// uid holds an issueUid, at most IssuePolls checks, then the wait for that issue to wait on its workflow task (AwaitTask). The
/// status is an error when the recompute or a reconcile fails, the record has no issue after the last check, or the issue does not wait.
ClassMethod Pass(uid As %String) As %Status
{
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set sc = ..Recompute()
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark)
    For poll = 1:1:..#IssuePolls {
        If $$$ISERR(sc) || (..IssueOf(uid) '= "") Quit
        Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
        If $$$ISOK(sc) && (..IssueOf(uid) = "") Hang 3
    }
    If $$$ISOK(sc) && (..IssueOf(uid) = "") Set sc = $$$ERROR($$$GeneralError, "The record " _ uid _ " holds no issue after " _ ..#IssuePolls _ " checks.")
    If $$$ISOK(sc) Set sc = ..AwaitTask(uid)
    Quit sc
}

/// Whether the issue waits on its workflow task and an analysis of it holds the task: the condition under which
/// IssueKpiFixture.ClearIssues and CloseWaiting close an issue through Issues.CloseOne, which cleans the task and the waiting process.
ClassMethod Waits(issue As %String) As %Boolean
{
    Quit ##class(OcuDocket.Product.Issues).WaitsOnWorkflow(issue) && ##class(OcuDocket.Test.Product.IssueKpiFixture).HoldsTask(issue)
}

/// Waits until the issue of the record with the uid waits on its workflow task (Waits), at most TaskPolls checks, so that the issue
/// can be closed without leaving its analysis waiting when the class ends. The status is an error when the issue does not wait after
/// the last check.
ClassMethod AwaitTask(uid As %String) As %Status
{
    Set issue = ..IssueOf(uid)
    Set waits = 0
    For poll = 1:1:..#TaskPolls {
        Set waits = ..Waits(issue)
        If waits Quit
        If poll < ..#TaskPolls Hang 3
    }
    If 'waits Quit $$$ERROR($$$GeneralError, "The issue of " _ uid _ " does not wait on its workflow task after " _ ..#TaskPolls _ " checks.")
    Quit $$$OK
}

}
