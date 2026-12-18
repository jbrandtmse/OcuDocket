/// Pins the failure sentence that a failed Approve and a failed Confirm give the press record by the install kind: Fail passes
/// Action.Failed the key of its ShapeClass's FailureKey, so with no saved copy (an IPM install, which has no reset) the key ends in
/// -no-reset and with a saved copy it is the key that ends in the reset. The probes: a Shape that reads its saved copy from the
/// folder that ^||OcuDocketTest("folder") names (NoResetTextTest's ShapeSource), and an Approve and a Confirm whose ShapeClass is
/// that Shape and whose Failed records the key in ^||OcuDocketTest("failureKey") in place of writing the entry, the candidate and the
/// press record; they wait for no issue and queue no reconcile. Each test makes a temporary folder and removes it. It needs no step
/// and no record.
Class OcuDocket.Test.Flow.NoResetPressTest Extends %UnitTest.TestCase
{

XData ApproveSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Approve
    {
    Parameter ShapeClass = "@PREFIX@";
    Method Failed(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, at As %String, result As %String, uid As %String, title As %String, choice As %String, reason As %String, failureKey As %String, Output changed As %Boolean) As %Status
    {
        Set changed = 1
        Set ^||OcuDocketTest("failureKey") = failureKey
        Quit $$$OK
    }
    Method AwaitAction(issueUid As %String)
    {
    }
    ClassMethod QueueReconcile() As %Status
    {
        Quit $$$OK
    }
    }
}

XData ConfirmSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Confirm
    {
    Parameter ShapeClass = "@PREFIX@";
    Method Failed(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, at As %String, result As %String, uid As %String, title As %String, choice As %String, reason As %String, failureKey As %String, Output changed As %Boolean) As %Status
    {
        Set changed = 1
        Set ^||OcuDocketTest("failureKey") = failureKey
        Quit $$$OK
    }
    ClassMethod QueueReconcile() As %Status
    {
        Quit $$$OK
    }
    }
}

/// The probes of Shape, Approve and Confirm.
Parameter ShapeProbe = "OcuDocket.Test.Flow.ProbeNoResetPressShape";

Parameter ApproveProbe = "OcuDocket.Test.Flow.ProbeNoResetApprove";

Parameter ConfirmProbe = "OcuDocket.Test.Flow.ProbeNoResetConfirm";

Property Folder As %String;

Method OnBeforeAllTests() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#ShapeProbe, $ClassMethod(fixture, "Source", "OcuDocket.Test.Flow.NoResetTextTest", "ShapeSource", ..#ShapeProbe, ""))
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#ApproveProbe, $ClassMethod(fixture, "Source", $ClassName(), "ApproveSource", ..#ApproveProbe, ..#ShapeProbe))
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#ConfirmProbe, $ClassMethod(fixture, "Source", $ClassName(), "ConfirmSource", ..#ConfirmProbe, ..#ShapeProbe))
    Quit sc
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ApproveProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ConfirmProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ShapeProbe)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..Folder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(..Folder)
    Set ^||OcuDocketTest("folder") = ..Folder
    Kill ^||OcuDocketTest("failureKey")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest("folder"), ^||OcuDocketTest("failureKey")
    Do ##class(%File).RemoveDirectoryTree(..Folder)
    Quit $$$OK
}

/// Writes the capture time into the folder: the folder then stands for a saved copy.
Method Capture()
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..Folder _ "capture-time")
    Do stream.WriteLine("2026-12-11T14:00:00Z")
    Do $$$AssertStatusOK(stream.%Save(), "wrote capture-time")
}

/// The key that the failed path of a new command of the probe class gives Action.Failed (empty when Failed was not reached).
Method FailedKey(probe As %String) As %String
{
    Kill ^||OcuDocketTest("failureKey")
    Set command = $ClassMethod(probe, "%New")
    If probe = ..#ApproveProbe {
        Set sc = command.Fail("", "", "2026-12-11T14:00:00Z", "failed", "zz-noreset", "A title", "A choice", "A reason", "", .changed)
    } Else {
        Set sc = command.Fail("", "", "2026-12-11T14:00:00Z", "failed", "zz-noreset", "A title", "A choice", "A reason", .changed)
    }
    Do $$$AssertEquals($Get(changed), 1, "the failed path says the state changed")
    Quit $Get(^||OcuDocketTest("failureKey"))
}

Method TestAFailedPressGivesTheKeyThatNamesNoResetWhereThereIsNoSavedCopy()
{
    Do $$$AssertEquals(..FailedKey(..#ApproveProbe), "items.failed.decision-action-no-reset", "Approve, a folder with no capture-time")
    Do $$$AssertEquals(..FailedKey(..#ConfirmProbe), "items.failed.job-action-no-reset", "Confirm, a folder with no capture-time")
    Set ^||OcuDocketTest("folder") = ""
    Do $$$AssertEquals(..FailedKey(..#ApproveProbe), "items.failed.decision-action-no-reset", "Approve, no folder")
    Do $$$AssertEquals(..FailedKey(..#ConfirmProbe), "items.failed.job-action-no-reset", "Confirm, no folder")
}

Method TestAFailedPressKeepsTheKeyWithTheResetWhereThereIsASavedCopy()
{
    Do ..Capture()
    Do $$$AssertEquals(..FailedKey(..#ApproveProbe), "items.failed.decision-action", "Approve, a capture time")
    Do $$$AssertEquals(..FailedKey(..#ConfirmProbe), "items.failed.job-action", "Confirm, a capture time")
}

}
