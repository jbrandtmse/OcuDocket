/// Pins OcuDocket.Ops.RoleDeclaration on an installed instance of the install tier (never on a development slot: it creates a
/// resource and a role): a declaration makes its resource with no public permission and its role with exactly the resources it
/// names, a repeat changes nothing, and a role that gained another resource is brought back to the declared ones. The probe
/// declaration is made at run time, and the probe's resource and role are removed again.
Class OcuDocket.Test.Product.RoleDeclarationTest Extends %UnitTest.TestCase
{

XData RoleSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.RoleDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter RoleName = "OcdZzRole";
    Parameter Description = "Probe role";
    Parameter Resources = "OcdZzResource:U,%DB_SC:R";
    Parameter ResourceName = "OcdZzResource";
    Parameter ResourceDescription = "Probe resource";
    }
}

Parameter Declaration = "OcuDocket.Test.Product.ZzRole";

Method OnBeforeAllTests() As %Status
{
    Do ..RemoveProbe()
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "RoleSource", ..#Declaration, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Declaration, text), "the probe declaration compiles")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Declaration)
    Do ..RemoveProbe()
    Quit $$$OK
}

/// Deletes the probe's role and resource. It switches to %SYS itself.
ClassMethod RemoveProbe()
{
    New $Namespace
    Set $Namespace = "%SYS"
    If ##class(Security.Roles).Exists("OcdZzRole") Do ##class(Security.Roles).Delete("OcdZzRole")
    If ##class(Security.Resources).Exists("OcdZzResource") Do ##class(Security.Resources).Delete("OcdZzResource")
}

/// The role's resources (the instance lists them in name order), and the resource's public permission, as "<resources>|<permission>"; "-" for what is missing.
ClassMethod State() As %String
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set resources = "-", permission = "-"
    If ##class(Security.Roles).Exists("OcdZzRole") {
        Do ##class(Security.Roles).Get("OcdZzRole", .role)
        Set resources = role("Resources")
    }
    If ##class(Security.Resources).Exists("OcdZzResource") {
        Do ##class(Security.Resources).Get("OcdZzResource", .resource)
        Set permission = "[" _ resource("PublicPermission") _ "]"
    }
    Quit resources _ "|" _ permission
}

Method TestTheDeclarationMakesItsResourceWithNoPublicPermissionAndItsRoleWithExactlyItsResources()
{
    Do ..RemoveProbe()
    Do $$$AssertEquals(..State(), "-|-", "neither exists to begin with")
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration applies")
    Do $$$AssertEquals(..State(), "%DB_SC:R,OcdZzResource:U|[]", "the role holds its resources and the resource is public to no one")
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "a repeat applies")
    Do $$$AssertEquals(..State(), "%DB_SC:R,OcdZzResource:U|[]", "and changes nothing")
}

Method TestARoleThatGainedAnotherResourceIsBroughtBack()
{
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration applies")
    Do $$$AssertStatusOK(..AddResource(), "the role gains another resource")
    Do $$$AssertTrue(..State() [ "%DB_SC:RW", "the role holds it")
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration applies again")
    Do $$$AssertEquals(..State(), "%DB_SC:R,OcdZzResource:U|[]", "the role holds exactly its resources again")
}

/// Gives the probe role a write on the SC database as well. It switches to %SYS itself.
ClassMethod AddResource() As %Status
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set properties("Resources") = "OcdZzResource:U,%DB_SC:RW"
    Quit ##class(Security.Roles).Modify("OcdZzRole", .properties)
}

}
