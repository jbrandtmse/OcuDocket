/// A test double: OcuDocket.Core.SavedCopy reading the folder that ^||OcuDocketTest("folder") names instead of the
/// sibling of ISC_DATA_DIRECTORY. It is not a test class.
Class OcuDocket.Test.Core.SavedCopyFolder Extends OcuDocket.Core.SavedCopy
{

ClassMethod Folder() As %String
{
    Quit $Get(^||OcuDocketTest("folder"))
}

}
