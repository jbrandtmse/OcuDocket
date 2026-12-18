/// Tier 2, on a stack and never on a developer slot: it changes security. The role OcuDocket_TableauReader and the account
/// ocudocket_tableau (OcuDocket.Ops.TableauReaderRole, the sibling of the Superset reader): the role holds no resource, reads
/// exactly the three views of the schema OcuDocket_BI_Tableau and none of the tables they read, and writes nothing; the account
/// holds only the role; a second Apply changes nothing; no password means no account; an account of that name that holds another
/// role is refused. A test makes the account with a password of its own and removes it, with the full name recorded for it. On an
/// instance whose environment holds the account's password (the real account of a stack installed with OCUDOCKET_TABLEAU=1, which
/// it never touches), every test is skipped, because the skip is taken in OnBeforeOneTest; when the account exists on an instance
/// whose environment holds none, every test fails.
Class OcuDocket.Test.Ops.TableauReaderRoleTest Extends %UnitTest.TestCase
{

Parameter Role = "OcuDocket.Ops.TableauReaderRole";

Property Made As %Boolean;

Method OnBeforeAllTests() As %Status
{
    Quit ##class(OcuDocket.Ops.TableauReaderRole).Apply()
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ..Made = 0
    If ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()) '= "" {
        If ##class(OcuDocket.Core.Config).Env($Parameter(..#Role, "PasswordVariable"), "") = "" {
            Quit $$$ERROR($$$GeneralError, "The account " _ ..Account() _ " exists on an instance whose environment holds no password for it.")
        }
        Do $$$AssertSkipped("the instance holds the real account " _ ..Account() _ ", whose password is in its environment")
        Quit $$$OK
    }
    Set ..Made = 1
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Made {
        Do ##class(OcuDocket.Ops.TableauReaderRole).Remove()
        If ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()) '= "" Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount(..Account())
    }
    Quit $$$OK
}

ClassMethod Account() As %String
{
    Quit $Parameter(..#Role, "AccountName")
}

/// What the instance holds about the role and the account, in %SYS, as one string.
ClassMethod Snapshot() As %String
{
    Quit ..SnapshotOf($Parameter(..#Role, "RoleName"), ..Account())
}

/// The security calls of Snapshot, in %SYS, where no OcuDocket class exists: the caller passes the names.
ClassMethod SnapshotOf(roleName As %String, account As %String) As %String [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set text = "role " _ $Select($$$ISERR(##class(Security.Roles).Get(roleName, .role)): "(no such role)", 1: $Get(role("Resources")))
    If ##class(Security.Users).Exists(account) {
        Do ##class(Security.Users).Get(account, .user)
        Set text = text _ "|user " _ $Get(user("Roles")) _ "," _ $Get(user("Enabled")) _ "," _ $Get(user("FullName")) _ "," _ $Get(user("ChangePassword"))
    }
    Quit text
}

/// The resources the role holds, in %SYS.
ClassMethod RoleResources() As %String
{
    Quit ..RoleResourcesOf($Parameter(..#Role, "RoleName"))
}

/// The security call of RoleResources, in %SYS, where no OcuDocket class exists: the caller passes the name.
ClassMethod RoleResourcesOf(roleName As %String) As %String [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    If $$$ISERR(##class(Security.Roles).Get(roleName, .role)) Quit "(no such role)"
    Quit $Get(role("Resources"))
}

/// Whether the account has the SQL privilege (one letter) on the view (type 3, the default) or the table (type 1): 1 or 0, and -1
/// when the check itself answers an error.
ClassMethod Holds(object As %String, action As %String, type As %Integer = 3) As %Integer
{
    Set answer = ##class(%SYSTEM.SQL.Security).CheckPrivilege(..Account(), type, object, action)
    If (answer '= 0) && (answer '= 1) Quit -1
    Quit answer
}

Method TestTheAccountHoldsOnlyTheRole()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.TableauReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account is made")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "OcuDocket_TableauReader", "it holds the one role and no other")
    Do $$$AssertEquals($Find("," _ ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()) _ ",", ",%All,"), 0, "it does not hold %All")
}

Method TestTheRoleHoldsNoResource()
{
    Do $$$AssertEquals(..RoleResources(), "", "the role holds no resource: the view privileges are all it has")
}

Method TestTheRoleReadsTheThreeViewsAndWritesNothing()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.TableauReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account is made")
    Set views = $Parameter(..#Role, "Tables")
    Do $$$AssertEquals($Length(views, ","), 3, "the role names three views")
    For i = 1:1:$Length(views, ",") {
        Set view = $Piece(views, ",", i)
        Do $$$AssertEquals($Piece(view, ".", 1), "OcuDocket_BI_Tableau", view _ " is in the schema of the Tableau views")
        Do $$$AssertEquals(..Holds(view, "s"), 1, "SELECT on " _ view)
        Do $$$AssertEquals(..Holds(view, "i"), 0, "no INSERT on " _ view)
        Do $$$AssertEquals(..Holds(view, "u"), 0, "no UPDATE on " _ view)
        Do $$$AssertEquals(..Holds(view, "d"), 0, "no DELETE on " _ view)
        Do $$$AssertEquals(..Holds(view, "a"), 0, "no ALTER on " _ view)
    }
    For table = "SC_Data.SupplyShipment", "SC_Data.Supplier", "SC_Data.SupplyShipmentLine", "SC_Data.BOM", "SC_Data.SalesOrderLine", "SC_Data.SalesOrder", "SC_Data.SalesShipmentLine", "SC_Data.PurchaseOrder" {
        Do $$$AssertEquals(..Holds(table, "s", 1), 0, "no SELECT on " _ table _ " (the views read the first seven; the eighth is outside them)")
    }
}

Method TestASecondApplyChangesNothing()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.TableauReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account is made")
    Set before = ..Snapshot()
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.TableauReaderRole).Apply(), "Apply runs again")
    Do $$$AssertEquals(..Snapshot(), before, "the role's resources and the account are as they were")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.TableauReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "Ensure runs again on the account that exists")
    Do $$$AssertEquals(..Snapshot(), before, "the existing account still holds only the role, as it did")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "OcuDocket_TableauReader", "and no other role was added")
    Do $$$AssertEquals(..Holds("OcuDocket_BI_Tableau.LateShipments", "s"), 1, "the grant stands")
    Do $$$AssertEquals(..Holds("SC_Data.SupplyShipment", "s", 1), 0, "and no base table was granted")
}

Method TestNoPasswordMakesNoAccount()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.TableauReaderRole).Ensure(""), "an empty password is not an error")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "", "no account is made")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).Env($Parameter(..#Role, "PasswordVariable"), ""), "", "the instance's environment holds no password for it")
}

Method TestAnAccountOfThatNameWithAnotherRoleIsRefused()
{
    If '..Made Quit
    Set password = ##class(OcuDocket.Ops.ServiceAccount).NewPassword()
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).EnsureAccount(..Account(), password, "OcuDocket_User", "Other", "OcuDocket_User", ""), "an account of the name that holds another role is made")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Ops.TableauReaderRole).Ensure(password), "the Tableau account is not made over it")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "OcuDocket_User", "its role is unchanged")
    Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount(..Account())
}

Method TestTheSupersetReaderAndItsRoleAreUntouched()
{
    Do $$$AssertEquals($Parameter(..#Role, "RoleName") '= $Parameter("OcuDocket.Ops.BiReaderRole", "RoleName"), 1, "the role is not the Superset reader's")
    Do $$$AssertEquals(..Account() '= $Parameter("OcuDocket.Ops.BiReaderRole", "AccountName"), 1, "the account is not the Superset reader's")
    Do $$$AssertEquals($Parameter(..#Role, "PasswordVariable") '= $Parameter("OcuDocket.Ops.BiReaderRole", "PasswordVariable"), 1, "the password variable is not the Superset reader's")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.BiReaderRole", "Tables"), "SC_Data.SupplyShipment,SC_Data.Supplier,SC_Data.SupplyShipmentLine", "the Superset reader's tables are as they were")
}

}
