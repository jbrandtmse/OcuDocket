/// Pins OcuDocket.Store.State: the change number and the changes-stopped flag, both 0 while unset, and the global that
/// holds them. The state version and the status call that read them are pinned in StateVersionTest and StatusTest. It is pure: it
/// needs an instance and nothing else, and it puts ^OcuDocket.State back as it was after each test.
Class OcuDocket.Test.Store.StateTest Extends %UnitTest.TestCase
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

Method TestUnsetStateReadsZero()
{
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), 0, "no change yet: the change number is 0")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 0, "changes are not stopped")
}

Method TestMovedAddsOneAndReturnsTheNewNumber()
{
    Do $$$AssertEquals(##class(OcuDocket.Store.State).Moved(), 1, "the first move returns 1")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).Moved(), 2, "the second returns 2")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), 2, "and the change number is 2")
}

Method TestStopChangesSetsTheFlag()
{
    Do ##class(OcuDocket.Store.State).StopChanges()
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 1, "changes are stopped")
    Do ##class(OcuDocket.Store.State).StopChanges()
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 1, "and stopping again leaves them stopped")
}

Method TestStoppingChangesLeavesTheChangeNumber()
{
    Do ##class(OcuDocket.Store.State).Moved()
    Do ##class(OcuDocket.Store.State).StopChanges()
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), 1, "the change number is untouched by StopChanges")
}

/// The state is a global of the SC database, the database a restore brings back.
Method TestTheStateIsKeptInTheGlobal()
{
    Do ##class(OcuDocket.Store.State).Moved()
    Do ##class(OcuDocket.Store.State).StopChanges()
    Do $$$AssertEquals($Data(^OcuDocket.State), 10, "^OcuDocket.State holds the values below its top node")
}

Method TestCountedSetsTheFirstTimeOnceAndTheLatestTimeWhenLater()
{
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "no press is counted: no first time")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), "", "and no latest time")
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:00:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "2026-12-02T10:00:00Z", "the first press sets the first time")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), "2026-12-02T10:00:00Z", "and the latest time")
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:07:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "2026-12-02T10:00:00Z", "a later press leaves the first time")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), "2026-12-02T10:07:00Z", "and moves the latest time")
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T09:00:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "2026-12-02T10:00:00Z", "an earlier instant leaves the first time")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), "2026-12-02T10:07:00Z", "and leaves the latest time")
    Do ##class(OcuDocket.Store.State).Counted("")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), "2026-12-02T10:07:00Z", "an empty instant counts nothing")
}

Method TestTheActionFlagIsSetByRecordActionApplied()
{
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "no action is applied while the flag is unset")
    Do ##class(OcuDocket.Store.State).RecordActionApplied()
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 1, "an applied action sets the flag")
    Do ##class(OcuDocket.Store.State).RecordActionApplied()
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 1, "and recording it again leaves it set")
}

Method TestStartsFreshAtTakesTheAfterBranchWhenItIsEarlier()
{
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:00:00Z")
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:12:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(1, 5, 30), "2026-12-02T10:17:00Z", "latest plus 5 minutes is before first plus 30")
}

Method TestStartsFreshAtTakesTheCapBranchWhenItIsEarlier()
{
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:00:00Z")
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:28:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(1, 5, 30), "2026-12-02T10:30:00Z", "first plus 30 is before latest plus 5")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(1, 5, 1), "2026-12-02T10:01:00Z", "a cap of 1 minute wins")
}

Method TestStartsFreshAtCrossesAMidnight()
{
    Do ##class(OcuDocket.Store.State).Counted("2026-12-31T23:58:30Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(1, 5, 30), "2027-01-01T00:03:30Z", "the day and the year turn over")
}

Method TestStartsFreshAtIsEmptyWhenNothingIsCountedOrTheDemoIsOff()
{
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(1, 5, 30), "", "nothing counted: nothing is due")
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:00:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(0, 5, 30), "", "the demo setting off: nothing is due")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).StartsFreshAt(1, 5, 30), "2026-12-02T10:05:00Z", "and with it on a press makes it due")
}

}
