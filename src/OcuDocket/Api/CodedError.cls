/// An exception that carries a code of contract/codes.json. An area throws it to answer a listed code, for example
/// Throw ##class(OcuDocket.Api.CodedError).%New("not-open"). A code the list does not hold answers as internal.
Class OcuDocket.Api.CodedError Extends %Exception.AbstractException
{

Method %OnNew(pCode As %String = "internal") As %Status [ Private ]
{
    Quit ##super("OcuDocket.Api.CodedError", pCode)
}

/// The status of this exception. It carries the code, so that CodeOf can read it back from a status.
Method OnAsStatus() As %Status [ Private ]
{
    Quit $$$ERROR($$$GeneralError, "OcuDocket coded error: " _ ..Code)
}

/// The code a status carries when it came from a CodedError, else an empty string.
ClassMethod CodeOf(status As %Status) As %String
{
    If $$$ISOK(status) Quit ""
    Set text = $System.Status.GetOneStatusText(status)
    If text '[ "OcuDocket coded error: " Quit ""
    Quit $Piece($Piece(text, "OcuDocket coded error: ", 2), " ", 1)
}

}
