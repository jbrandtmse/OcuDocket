/// A test double: OcuDocket.Api.ScreenFiles serving the folder that ^||OcuDocketTest("folder") names instead of the
/// manager directory's. It is not a test class.
Class OcuDocket.Test.Api.ScreenFilesFolder Extends OcuDocket.Api.ScreenFiles
{

ClassMethod Folder() As %String
{
    Quit $Get(^||OcuDocketTest("folder"))
}

}
