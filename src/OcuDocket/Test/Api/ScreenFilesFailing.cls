/// A test double: OcuDocket.Test.Api.ScreenFilesFolder whose type check throws, so a file's answer fails after its headers are
/// set. It is not a test class.
Class OcuDocket.Test.Api.ScreenFilesFailing Extends OcuDocket.Test.Api.ScreenFilesFolder
{

ClassMethod IsJson(type As %String) As %Boolean
{
    Throw ##class(%Exception.General).%New("ScreenFilesFailing", 5001, , "a failure after the headers were set")
}

}
