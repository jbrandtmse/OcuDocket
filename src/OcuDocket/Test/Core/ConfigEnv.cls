/// A test double: OcuDocket.Core.Config reading its OCUDOCKET_ values from ^||OcuDocketTest("env", <name>) instead of
/// the process environment (a name is present when the node exists, whatever its value; ^||OcuDocketTest("isSetFails") makes the
/// presence read fail), and the text of the copied release/steps from ^||OcuDocketTest("release"). It is not a test class.
Class OcuDocket.Test.Core.ConfigEnv Extends OcuDocket.Core.Config
{

ClassMethod Env(name As %String, default As %String) As %String
{
    Set value = $Get(^||OcuDocketTest("env", name))
    Quit $Select(value '= "": value, 1: default)
}

ClassMethod IsSet(name As %String) As %Boolean
{
    If $Get(^||OcuDocketTest("isSetFails")) Throw ##class(%Exception.General).%New("IsSet", 5001, , "the environment cannot be read")
    Quit $Data(^||OcuDocketTest("env", name))#2
}

ClassMethod ReleaseSteps() As %String
{
    Quit $Get(^||OcuDocketTest("release"))
}

}
