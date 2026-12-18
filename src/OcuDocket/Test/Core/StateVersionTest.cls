/// Pins OcuDocket.Core.StateVersion.Current: the reset number, a hyphen and the change number of OcuDocket.Store.State. The
/// instance's state ^OcuDocket.State is put back as it was after each test.
Class OcuDocket.Test.Core.StateVersionTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketStateSaved
    Merge ^||OcuDocketStateSaved = ^OcuDocket.State
    Kill ^OcuDocket.State
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||OcuDocketStateSaved
    Kill ^||OcuDocketStateSaved
    Quit $$$OK
}

Method TestCurrentIsResetNumberDashChangeNumber()
{
    Set version = ##class(OcuDocket.Core.StateVersion).Current()
    Do $$$AssertTrue(version ? 1.N1"-"1.N, "the state version is <reset number>-<change number>: " _ version)
    Do $$$AssertEquals($Piece(version, "-", 1), ##class(OcuDocket.Core.SavedCopy).ResetNumber(), "the first part is the reset number")
    Do $$$AssertEquals($Piece(version, "-", 2), ##class(OcuDocket.Store.State).ChangeNumber(), "the second part is the change number")
    Do $$$AssertEquals($Piece(version, "-", 2), 0, "and it is 0 while nothing has moved")
}

Method TestTheChangeNumberFollowsMoved()
{
    Do ##class(OcuDocket.Store.State).Moved()
    Do ##class(OcuDocket.Store.State).Moved()
    Set version = ##class(OcuDocket.Core.StateVersion).Current()
    Do $$$AssertEquals($Piece(version, "-", 2), 2, "two changes: the second part is 2")
    Do $$$AssertEquals($Piece(version, "-", 1), ##class(OcuDocket.Core.SavedCopy).ResetNumber(), "the reset number is untouched")
}

}
