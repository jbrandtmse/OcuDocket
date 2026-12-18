/// Pins that the test classes which plant the test plug-ins pass the status of the fixture's Unplant (the plug-in files and the
/// recycle of the web jobs) on to the run, so that a failed removal fails the run instead of showing up as errors in a later
/// class. The callers read their fixture through a class parameter. Each caller is run through a subclass made here, whose Fixture
/// parameter names a stand-in fixture (a CandidateKpiFixture whose Unplant answers an error and whose Unload, DropRows and
/// DropJobRows do nothing), and the status that its OnAfterAllTests hands to the run must be that error. The callers are
/// ApproveTest and ConfirmTest (OnAfterAllTests returns the status of TearDown) and the tier 3 classes ApproveFlowTest and
/// ConfirmFlowTest (OnAfterAllTests returns the status of Unplant). The subclasses' Clean does nothing. The teardowns put back the
/// state they saved; those of ApproveTest and ConfirmTest also restart the change item, remove their command classes and kill
/// ^OcuDocket.Test. The class saves ^OcuDocket.Test before and puts it back after, and starts the change item again when a restart
/// left it stopped. STACK ONLY: the teardown restarts the change item. The classes are compiled in OnBeforeAllTests and removed in
/// OnAfterAllTests.
Class OcuDocket.Test.Flow.UnplantStatusTest Extends %UnitTest.TestCase
{

Parameter Fixture = "OcuDocket.Test.Flow.ZzFailingUnplant";

Parameter ApproveProbe = "OcuDocket.Test.Flow.ZzApproveTearDownProbe";

Parameter ConfirmProbe = "OcuDocket.Test.Flow.ZzConfirmTearDownProbe";

Parameter ApproveFlowProbe = "OcuDocket.Test.Flow.ZzApproveFlowUnplantProbe";

Parameter ConfirmFlowProbe = "OcuDocket.Test.Flow.ZzConfirmFlowUnplantProbe";

/// The text of the error the stand-in's Unplant answers.
Parameter Cause = "zz unplant failed";

/// The stand-in fixture: its Unplant answers an error, and its Unload, DropRows and DropJobRows (which the teardowns call) do
/// nothing.
XData FixtureSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Test.Product.CandidateKpiFixture
    {
    ClassMethod Unplant() As %Status
    {
        Quit $$$ERROR($$$GeneralError, "@PREFIX@")
    }
    ClassMethod Unload()
    {
    }
    ClassMethod DropRows()
    {
    }
    ClassMethod DropJobRows()
    {
    }
    }
}

/// A subclass of a caller that reads the stand-in as its fixture, with a Clean that does nothing.
XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends @PREFIX@
    {
    Parameter Fixture = "OcuDocket.Test.Flow.ZzFailingUnplant";
    ClassMethod Clean()
    {
    }
    }
}

/// A subclass of a tier 3 class that reads the stand-in as its fixture.
XData FlowProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends @PREFIX@
    {
    Parameter Fixture = "OcuDocket.Test.Flow.ZzFailingUnplant";
    }
}

Method OnBeforeAllTests() As %Status
{
    Kill ^||UnplantStatusTestSaved
    Merge ^||UnplantStatusTestSaved = ^OcuDocket.Test
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Fixture, $ClassMethod(fixture, "Source", $ClassName(), "FixtureSource", ..#Fixture, ..#Cause))
    If $$$ISOK(sc) Set sc = ..Probe(..#ApproveProbe, "ProbeSource", "OcuDocket.Test.Flow.ApproveTest")
    If $$$ISOK(sc) Set sc = ..Probe(..#ConfirmProbe, "ProbeSource", "OcuDocket.Test.Flow.ConfirmTest")
    If $$$ISOK(sc) Set sc = ..Probe(..#ApproveFlowProbe, "FlowProbeSource", "OcuDocket.Test.Tier3.Flow.ApproveFlowTest")
    If $$$ISOK(sc) Set sc = ..Probe(..#ConfirmFlowProbe, "FlowProbeSource", "OcuDocket.Test.Tier3.Flow.ConfirmFlowTest")
    Do $$$AssertStatusOK(sc, "the stand-in fixture and the four probes compile")
    Quit $$$OK
}

/// Makes the probe class from the XData, as a subclass of the parent.
ClassMethod Probe(name As %String, xdata As %String, parent As %String) As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", name, $ClassMethod(fixture, "Source", $ClassName(), xdata, name, parent))
}

Method OnAfterAllTests() As %Status
{
    For name = ..#ApproveProbe, ..#ConfirmProbe, ..#ApproveFlowProbe, ..#ConfirmFlowProbe, ..#Fixture {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
    Kill ^OcuDocket.Test
    Merge ^OcuDocket.Test = ^||UnplantStatusTestSaved
    Kill ^||UnplantStatusTestSaved
    Quit $$$OK
}

/// Runs OnAfterAllTests of a caller whose Fixture is the stand-in and returns the status it hands to the run. The caller is made
/// ready as its OnBeforeAllTests would: its loaded marker set (marker, for ApproveTest and ConfirmTest) or its Ready property set
/// (marker "", for the tier 3 classes), and its saved state is the state as it is now, which the teardown puts back.
ClassMethod AfterAllOf(probe As %String, marker As %String, saved As %String) As %Status
{
    Kill @saved
    Merge @saved = ^OcuDocket.State
    If marker '= "" Set @marker = 1
    Set instance = $ClassMethod(probe, "%New", "OnAfterAllTests")
    If marker = "" Set instance.Ready = 1
    Quit instance.OnAfterAllTests()
}

/// The pin on a status: an error that holds the stand-in's text.
Method AssertCause(status As %Status, what As %String)
{
    Do $$$AssertStatusNotOK(status, what _ " is an error")
    Do $$$AssertTrue($System.Status.GetErrorText(status) [ ..#Cause, what _ " is the error of the fixture's Unplant: " _ $System.Status.GetErrorText(status))
}

/// Asserts that the change item runs after a teardown that restarted it, starting it again when the restart left it stopped.
Method AssertChangesRun()
{
    Do $$$AssertTrue(##class(OcuDocket.Test.Ops.AfterInstallTest).ChangesRunning(), "the change item runs after the teardown")
}

Method TestTheApproveTestTearDownPassesTheUnplantStatus()
{
    Do ..AssertCause(..AfterAllOf(..#ApproveProbe, "^||ApproveLoaded", "^||ApproveStateSaved"), "the status of ApproveTest.OnAfterAllTests, which is TearDown's")
    Do ..AssertChangesRun()
}

Method TestTheConfirmTestTearDownPassesTheUnplantStatus()
{
    Do ..AssertCause(..AfterAllOf(..#ConfirmProbe, "^||ConfirmLoaded", "^||ConfirmStateSaved"), "the status of ConfirmTest.OnAfterAllTests, which is TearDown's")
    Do ..AssertChangesRun()
}

Method TestTheTierThreeFlowClassesPassTheUnplantStatus()
{
    Do ..AssertCause(..AfterAllOf(..#ApproveFlowProbe, "", "^||ApproveFlowState"), "the status of ApproveFlowTest.OnAfterAllTests, which is Unplant's")
    Do ..AssertCause(..AfterAllOf(..#ConfirmFlowProbe, "", "^||ConfirmFlowState"), "the status of ConfirmFlowTest.OnAfterAllTests, which is Unplant's")
}

}
