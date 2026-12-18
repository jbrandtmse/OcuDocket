/// Pins OcuDocket.Test.Product.MinuteTask, the helper that holds and releases the product's minute task (SC.Tasks.MasterTask) for
/// the forced tests of Story 33.2: the task is found in the task manager, a hold is read back as held and a release as not held, a
/// hold or a release that is repeated is no error, and the namespace of the caller is the same after each call. The task is released
/// in every path, and by the teardown of the class. STACK ONLY, NEVER A DEVELOPMENT SLOT: the product stops moving its analyses
/// while the task is held.
Class OcuDocket.Test.Product.MinuteTaskTest Extends %UnitTest.TestCase
{

Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Set sc = ##class(OcuDocket.Test.Product.MinuteTask).Release()
    Quit sc
}

Method TestTheTaskIsFoundInTheTaskManagerAndTheNamespaceIsKept()
{
    Set before = $Namespace
    Set id = ##class(OcuDocket.Test.Product.MinuteTask).Id()
    Do $$$AssertNotEquals(id, "", "the task manager holds the product's minute task (id " _ id _ ")")
    Do $$$AssertEquals($Namespace, before, "the caller's namespace is the same after the call")
}

Method TestAHoldIsReadBackAsHeldAndAReleaseAsNotHeld()
{
    Set task = "OcuDocket.Test.Product.MinuteTask"
    Set before = $Namespace
    Do $$$AssertStatusOK($ClassMethod(task, "Hold"), "the task is held")
    Do $$$AssertTrue($ClassMethod(task, "Held"), "and reads as held")
    Do $$$AssertStatusOK($ClassMethod(task, "Hold"), "a second hold is no error")
    Do $$$AssertTrue($ClassMethod(task, "Held"), "and it is still held")
    Do $$$AssertStatusOK($ClassMethod(task, "Release"), "the task is released")
    Do $$$AssertNotTrue($ClassMethod(task, "Held"), "and reads as running")
    Do $$$AssertStatusOK($ClassMethod(task, "Release"), "a second release is no error")
    Do $$$AssertNotTrue($ClassMethod(task, "Held"), "and it is still running")
    Do $$$AssertEquals($Namespace, before, "the caller's namespace is the same after every call")
}

}
