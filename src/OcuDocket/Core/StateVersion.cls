/// The state version: the reset number and the change number, compared for equality only.
Class OcuDocket.Core.StateVersion Extends %RegisteredObject
{

/// The current state version, written <reset number>-<change number>: the reset number of the saved copy (OcuDocket.Core.SavedCopy)
/// and the change number of the instance (OcuDocket.Store.State).
ClassMethod Current() As %String
{
    Quit ##class(OcuDocket.Core.SavedCopy).ResetNumber() _ "-" _ ##class(OcuDocket.Store.State).ChangeNumber()
}

}
