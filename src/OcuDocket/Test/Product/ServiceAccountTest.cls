/// Pins OcuDocket.Ops.ServiceAccount on an installed instance of the install tier (never on a development slot: it changes an
/// account's roles and password): a new password for every Raise, which is compared in memory and never printed; the third role
/// held only between Raise and Lower; a repeat's Keep leaving the password and the credential as they are while Works says the
/// stored credential signs in, and Works saying so no more once the account's password is another; the account never holding %All; the client authenticating as the account; the data model's
/// write refused after Lower; an existing account of another kind refused; Remove taking OcuDocket's account and the credential,
/// and leaving an account that holds another role; and a failing declaration (a KPI declaration with a bad name, which
/// refuses) stopping the installer's run with the account lowered all the same. It ends with Lower.
Class OcuDocket.Test.Product.ServiceAccountTest Extends %UnitTest.TestCase
{

Parameter Other = "ocdzzother";

Parameter Kpi = "OcuDocket.Test.Product.ZzKpi";

XData KpiSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.KpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "Zzbad";
    Parameter CubeName = "OcuZzKpi";
    Parameter Measure = "LotCount";
    }
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Kpi)
    Do ##class(OcuDocket.Ops.ServiceAccount).Lower()
    Do ..RemoveOther()
    Quit $$$OK
}

/// The password the credential holds, for comparison in memory only.
ClassMethod Stored() As %String
{
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Quit password
}

/// The status code of the data API for a uid that does not exist: not-found when the call is authenticated.
ClassMethod Probe() As %String
{
    Quit ##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Product.DataApi).Get("productinventories", "zz-none", .record))
}

Method TestEveryRaiseSetsANewPassword()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "the first Raise succeeds")
    Set first = ..Stored()
    Do $$$AssertEquals($Length(first), 32, "the password is the Base64 of 24 random bytes")
    Do $$$AssertEquals(..Probe(), "not-found", "the client authenticates with it")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "the second Raise succeeds")
    Set second = ..Stored()
    Do $$$AssertEquals($Length(second), 32, "the second password has the same form")
    Do $$$AssertTrue(first '= second, "it is a new password")
    Do $$$AssertEquals(..Probe(), "not-found", "the client authenticates with the new password")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "Lower succeeds")
    Do $$$AssertEquals(..Stored(), second, "Lower keeps the password")
    Do $$$AssertEquals(..Probe(), "not-found", "and the client still authenticates")
}

Method TestKeepLeavesAWorkingPasswordAndWorksSaysWhenItIsRefused()
{
    Set admin = $Parameter("OcuDocket.Ops.ServiceAccount", "AdminRole")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise succeeds")
    Set first = ..Stored()
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).Works(), 1, "the stored credential signs in after Raise")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "Lower succeeds")
    Set printed = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Ops.ServiceAccount", "Keep")
    Do $$$AssertEquals($Length(printed), 0, "Keep writes nothing to the terminal")
    Do $$$AssertEquals(..Stored(), first, "Keep leaves the credential's password as it is")
    Do $$$AssertEquals(..Probe(), "not-found", "and the client still authenticates")
    Do $$$AssertTrue(("," _ ##class(OcuDocket.Ops.ServiceAccount).RolesHeld() _ ",") [ ("," _ admin _ ","), "Keep gives the account its third role, as Raise does")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "Lower succeeds again")
    Do $$$AssertEquals(..Stored(), first, "and it keeps the password too")
    Do $$$AssertStatusOK(..SetServicePassword(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account's password is made another")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).Works(), 0, "the stored credential is refused, and Works says so")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise gives the account a new password")
    Do $$$AssertTrue(..Stored() '= first, "which is not the old one")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).Works(), 1, "and the stored credential signs in again")
    Do ##class(OcuDocket.Ops.ServiceAccount).Remove()
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).Works(), 0, "with no account and no credential, nothing signs in")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Ops.ServiceAccount).Keep(), "and Keep refuses to make the account")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).Exists(), 0, "it makes no account")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise makes the account again")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "and Lower leaves it as an install does")
}

Method TestTheThirdRoleIsHeldOnlyBetweenRaiseAndLower()
{
    Set roles = $Parameter("OcuDocket.Ops.ServiceAccount", "Roles"), admin = $Parameter("OcuDocket.Ops.ServiceAccount", "AdminRole")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise succeeds")
    Set held = ##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
    Do $$$AssertTrue(("," _ held _ ",") [ ("," _ admin _ ","), "after Raise the account holds the third role")
    Do $$$AssertEquals($Length(held, ","), 3, "and two others")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "Lower succeeds")
    Set held = ##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
    Do $$$AssertEquals($Length(held, ","), $Length(roles, ","), "after Lower the account holds as many roles as the data API's and the analytics API's")
    Do $$$AssertTrue(##class(OcuDocket.Ops.Installer).HoldsOnly(held, roles), "and they are those roles")
    Do $$$AssertEquals(("," _ held _ ",") [ ",%All,", 0, "it never holds %All")
}

Method TestAFailingDeclarationStopsTheRunAndTheAccountIsLoweredAllTheSame()
{
    Set roles = $Parameter("OcuDocket.Ops.ServiceAccount", "Roles"), admin = $Parameter("OcuDocket.Ops.ServiceAccount", "AdminRole")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "KpiSource", ..#Kpi, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Kpi, text), "the probe KPI declaration compiles")
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Kpi)
    Do $$$AssertStatusNotOK(sc, "the run stops at the KPI declaration")
    Set message = $SYSTEM.Status.GetErrorText(sc)
    Do $$$AssertTrue(message [ ..#Kpi, "and names its class")
    Do $$$AssertTrue(message [ "not Ocu and letters", "with the KPI type's refusal of a bad name")
    Set held = ##class(OcuDocket.Ops.ServiceAccount).RolesHeld()
    Do $$$AssertEquals(("," _ held _ ",") [ ("," _ admin _ ","), 0, "the account no longer holds the third role")
    Do $$$AssertTrue(##class(OcuDocket.Ops.Installer).HoldsOnly(held, roles), "it holds the two roles it keeps")
}

Method TestTheDataModelRefusesAWriteAfterLower()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "Lower succeeds")
    Set sc = ##class(OcuDocket.Product.Client).Send("POST", "scmodel/v1/objects", {"objectName": "OcuZzDenied"}, .reply, .httpCode)
    Do $$$AssertEquals(httpCode, 403, "the data model's write is refused with 403")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "and answers internal")
    Set sc = ##class(OcuDocket.Product.Client).Send("GET", "scmodel/v1/objects", "", .reply, .httpCode)
    Do $$$AssertEquals(httpCode, 200, "its read stays open to the data API's role")
    Do $$$AssertStatusOK(sc, "and returns the objects")
}

Method TestThePasswordIsNeverPrintedReturnedOrKeptWhereItCouldBeRead()
{
    Set before = ..Stored()
    Set printed = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Ops.ServiceAccount", "Raise")
    Set password = ..Stored()
    Do $$$AssertTrue(($Length(password) > 0) && (password '= before), "Raise stored a new password")
    Set printedLower = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Ops.ServiceAccount", "Lower")
    Do $$$AssertEquals($Length(printed) + $Length(printedLower), 0, "Raise and Lower write nothing to the terminal")
    Set sc = ##class(OcuDocket.Product.Client).Send("GET", "scdata/v1/zz-no-such-path/zz-none", "", .reply, .httpCode)
    Do $$$AssertStatusNotOK(sc, "a call that fails returns an error status")
    Do $$$AssertEquals($Find($SYSTEM.Status.GetErrorText(sc), password), 0, "which does not hold the password")
    Do ..RemoveOther()
    Do $$$AssertStatusOK(..CreateOther(), "an account with another role is made")
    Set sc = ##class(OcuDocket.Ops.Installer).EnsureAccount(..#Other, password, "SC_SC_API_CRUD", "Other", "SC_SC_API_CRUD", "Use another name.")
    Do ..RemoveOther()
    Do $$$AssertStatusNotOK(sc, "EnsureAccount refuses that account")
    Do $$$AssertEquals($Find($SYSTEM.Status.GetErrorText(sc), password), 0, "and its refusal does not hold the password")
    Set found = 0, ref = $Name(^OcuDocket.Config)
    For {
        Set ref = $Query(@ref)
        Quit:(ref = "")
        Quit:($Extract(ref, 1, $Length("^OcuDocket.Config")) '= "^OcuDocket.Config")
        If $Find(ref _ " " _ @ref, password) Set found = 1
    }
    Do $$$AssertEquals(found, 0, "the installer's record holds no password")
    Set stored = $Get(^Ens.Conf.CredentialsD(##class(OcuDocket.Product.Client).#CredentialsId))
    Do $$$AssertTrue($Length(stored) > 0, "the credential is stored in the product's own data")
    Do $$$AssertEquals($Find(stored, password), 0, "and that stored record does not hold the password, which the instance keeps apart")
}

Method TestAnAccountOfAnotherKindIsRefusedAndLeftAlone()
{
    Do ..RemoveOther()
    Do $$$AssertStatusOK(..CreateOther(), "an account with another role is made")
    Set sc = ##class(OcuDocket.Ops.Installer).EnsureAccount(..#Other, "Zz-other-pw-1", "SC_SC_API_CRUD", "Other", "SC_SC_API_CRUD", "Use another name.")
    Do $$$AssertStatusNotOK(sc, "EnsureAccount refuses it")
    Set text = $SYSTEM.Status.GetOneStatusText(sc)
    Do $$$AssertTrue(text [ (..#Other _ " already exists and is not an OcuDocket account. Use another name."), "with a plain message that names the account")
    Do $$$AssertEquals(..OtherRoles(), "%Operator", "the account keeps its role")
    Do ..RemoveOther()
}

Method TestRemoveTakesOnlyOcuDocketsAccountAndTheCredential()
{
    Set roles = $Parameter("OcuDocket.Ops.ServiceAccount", "Roles"), admin = $Parameter("OcuDocket.Ops.ServiceAccount", "AdminRole")
    Set id = ##class(OcuDocket.Product.Client).#CredentialsId
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise succeeds")
    Do $$$AssertStatusOK(..SetServiceRoles(roles _ "," _ admin _ ",%Operator"), "the account is given a role that is not OcuDocket's")
    Do ##class(OcuDocket.Ops.ServiceAccount).Remove()
    Do $$$AssertTrue(##class(OcuDocket.Ops.ServiceAccount).Exists(), "Remove leaves an account that holds another role")
    Do $$$AssertStatusOK(..SetServiceRoles(roles _ "," _ admin), "the account holds OcuDocket's roles only again")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise stores the credential again")
    Do ##class(OcuDocket.Ops.ServiceAccount).Remove()
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).Exists(), 0, "Remove takes OcuDocket's account")
    Do $$$AssertEquals(##class(Ens.Config.Credentials).%ExistsId(id), 0, "and the credential")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "Raise makes the account again")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Lower(), "and Lower leaves it as an install does")
    Do $$$AssertEquals(..Probe(), "not-found", "the client authenticates as it")
}

/// Sets the service account's password, so that the stored credential is refused.
ClassMethod SetServicePassword(password As %String) As %Status
{
    Set name = $Parameter("OcuDocket.Ops.ServiceAccount", "Name")
    New $Namespace
    Set $Namespace = "%SYS"
    Set properties("Password") = password
    Quit ##class(Security.Users).Modify(name, .properties)
}

/// Sets the service account's roles, for the test of Remove.
ClassMethod SetServiceRoles(roles As %String) As %Status
{
    Set name = $Parameter("OcuDocket.Ops.ServiceAccount", "Name")
    New $Namespace
    Set $Namespace = "%SYS"
    Set properties("Roles") = roles
    Quit ##class(Security.Users).Modify(name, .properties)
}

/// An account that holds a role of its own.
ClassMethod CreateOther() As %Status
{
    New $Namespace
    Set $Namespace = "%SYS"
    Quit ##class(Security.Users).Create(..#Other, "%Operator", "Zz-other-pw-1", "Other", "SC", , , 0, 1)
}

ClassMethod OtherRoles() As %String
{
    New $Namespace
    Set $Namespace = "%SYS"
    Do ##class(Security.Users).Get(..#Other, .properties)
    Quit $Get(properties("Roles"))
}

ClassMethod RemoveOther()
{
    New $Namespace
    Set $Namespace = "%SYS"
    If ##class(Security.Users).Exists(..#Other) Do ##class(Security.Users).Delete(..#Other)
}

}
