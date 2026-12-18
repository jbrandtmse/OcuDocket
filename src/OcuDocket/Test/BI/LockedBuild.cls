Include %occErrors

/// A test stand-in for the product's cube build, for OcuDocket.BI.BuildCubes.Build: its Build answers the cube's lock (status code $$$NoCubeLock, 20005)
/// a set number of times, then ends OK, and counts the calls. A test sets Locks (a number of locked answers, or "always"), and
/// Failure (a status text that is not a lock, to answer at once, with the general error code), in the process-private global ^||OcuDocketLockedBuild.
Class OcuDocket.Test.BI.LockedBuild Extends %RegisteredObject
{

/// Sets what the next calls answer and clears the count.
ClassMethod Plan(locks As %String = 0, failure As %String = "")
{
    Kill ^||OcuDocketLockedBuild
    Set ^||OcuDocketLockedBuild("locks") = locks
    Set ^||OcuDocketLockedBuild("failure") = failure
    Set ^||OcuDocketLockedBuild("calls") = 0
}

/// The number of calls since Plan.
ClassMethod Calls() As %Integer
{
    Quit +$Get(^||OcuDocketLockedBuild("calls"))
}

ClassMethod Build(cubeName As %String) As %Status
{
    Set calls = $Increment(^||OcuDocketLockedBuild("calls"))
    Set failure = $Get(^||OcuDocketLockedBuild("failure"))
    If failure '= "" Quit $$$ERROR($$$GeneralError, failure)
    Set locks = $Get(^||OcuDocketLockedBuild("locks"))
    If (locks = "always") || (calls <= +locks) Quit $$$ERROR($$$NoCubeLock, cubeName, "LockedBuild")
    Quit $$$OK
}

}
