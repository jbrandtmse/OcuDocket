/// Tier 2, on a stack and never on a developer slot: it changes security. The role OcuDocket_BiReader and the account
/// ocudocket_bi: the account holds only the role, the role reads exactly the three tables and writes nothing, a second Apply changes
/// nothing, and no password means no account. A test makes the account with a password of its own and removes it, with the full
/// name recorded for it. Each test skips on an instance whose environment holds the account's password (the real account of a stack
/// started with Superset, which it never touches), and fails when the account exists on an instance whose environment holds none.
Class OcuDocket.Test.Ops.BiReaderRoleTest Extends %UnitTest.TestCase
{

Property Made As %Boolean;

Method OnBeforeAllTests() As %Status
{
    Quit ##class(OcuDocket.Ops.BiReaderRole).Apply()
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ..Made = 0
    If ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()) '= "" {
        If ##class(OcuDocket.Core.Config).Env($Parameter("OcuDocket.Ops.BiReaderRole", "PasswordVariable"), "") = "" {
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
        Do ##class(OcuDocket.Ops.BiReaderRole).Remove()
        If ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()) '= "" Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount(..Account())
    }
    Quit $$$OK
}

ClassMethod Account() As %String
{
    Quit $Parameter("OcuDocket.Ops.BiReaderRole", "AccountName")
}

/// What the instance holds about the role and the account, in %SYS, as one string.
ClassMethod Snapshot() As %String
{
    Set roleName = $Parameter("OcuDocket.Ops.BiReaderRole", "RoleName"), account = ..Account()
    Quit ..SnapshotOf(roleName, account)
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
    Quit ..RoleResourcesOf($Parameter("OcuDocket.Ops.BiReaderRole", "RoleName"))
}

/// The security call of RoleResources, in %SYS, where no OcuDocket class exists: the caller passes the name.
ClassMethod RoleResourcesOf(roleName As %String) As %String [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    If $$$ISERR(##class(Security.Roles).Get(roleName, .role)) Quit "(no such role)"
    Quit $Get(role("Resources"))
}

/// Whether the account has the SQL privilege (one letter) on the table: 1 or 0, and -1 when the check itself answers an error.
ClassMethod Holds(table As %String, action As %String) As %Integer
{
    Set answer = ##class(%SYSTEM.SQL.Security).CheckPrivilege(..Account(), 1, table, action)
    If (answer '= 0) && (answer '= 1) Quit -1
    Quit answer
}

/// Every SQL privilege the role holds, as the text "namespace|object|privilege|grantable" of each table or column privilege, and
/// "admin|namespace" for a row of the role's administrative privileges, in %SYS where those are kept. A privilege on a view, a
/// procedure or a column is in the same list, so a grant of any kind beyond the three tables shows up as one more entry.
ClassMethod PrivilegesOf(roleName As %String) As %List
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set held = ""
    Set result = ##class(%ResultSet).%New("Security.SQLPrivileges:DirectPrivileges")
    Set sc = result.Execute(roleName)
    If $$$ISERR(sc) Quit $ListBuild("(the privileges could not be read)")
    While result.Next() {
        Set held = held _ $ListBuild(result.Get("Namespace") _ "|" _ result.Get("SQLObject") _ "|" _ result.Get("Privilege") _ "|" _ result.Get("Grantable"))
    }
    Do result.Close()
    Set admin = ##class(%ResultSet).%New("Security.SQLAdminPrivilegeSet:DirectPrivileges")
    Set sc = admin.Execute(roleName)
    If $$$ISERR(sc) Quit held _ $ListBuild("(the administrative privileges could not be read)")
    While admin.Next() {
        Set held = held _ $ListBuild("admin|" _ admin.Get("Namespace"))
    }
    Do admin.Close()
    Quit held
}

/// The privileges of the role are exactly SELECT on the three tables the report reads, named here: no other table, no other privilege (INSERT,
/// UPDATE, DELETE, ALTER, REFERENCES, EXECUTE), no column, view or procedure privilege, no administrative privilege, and nothing
/// that can be granted on. It reads the role only, so it runs on a stack that holds the real account too.
Method TestTheRoleHoldsExactlySelectOnTheThreeTables()
{
    Set expected = ""
    For table = "SC_Data.SupplyShipment", "SC_Data.Supplier", "SC_Data.SupplyShipmentLine" {
        Set expected = expected _ $ListBuild($Namespace _ "|1," _ table _ "|s|0")
    }
    Set held = ..PrivilegesOf($Parameter("OcuDocket.Ops.BiReaderRole", "RoleName"))
    Set extra = "", pointer = 0
    While $ListNext(held, pointer, entry) {
        If '$ListFind(expected, entry) Set extra = extra _ $ListBuild(entry)
    }
    Set missing = "", pointer = 0
    While $ListNext(expected, pointer, entry) {
        If '$ListFind(held, entry) Set missing = missing _ $ListBuild(entry)
    }
    Do $$$AssertEquals($ListToString(extra, "; "), "", "the role holds no privilege beyond SELECT on its three tables")
    Do $$$AssertEquals($ListToString(missing, "; "), "", "and holds each of the three")
    Do $$$AssertEquals($ListLength(held), 3, "three privileges in all")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.BiReaderRole", "Tables"), "SC_Data.SupplyShipment,SC_Data.Supplier,SC_Data.SupplyShipmentLine", "and the role's list of tables is those three")
}

Method TestTheAccountHoldsOnlyTheRole()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.BiReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account is made")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "OcuDocket_BiReader", "it holds the one role and no other")
    Do $$$AssertEquals($Find("," _ ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()) _ ",", ",%All,"), 0, "it does not hold %All")
}

Method TestTheRoleHoldsNoResource()
{
    Do $$$AssertEquals(..RoleResources(), "", "the role holds no resource: the table privileges are all it has")
}

Method TestTheRoleReadsTheThreeTablesAndWritesNothing()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.BiReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account is made")
    Set tables = $Parameter("OcuDocket.Ops.BiReaderRole", "Tables")
    Do $$$AssertEquals($Length(tables, ","), 3, "the role names three tables")
    For i = 1:1:$Length(tables, ",") {
        Set table = $Piece(tables, ",", i)
        Do $$$AssertEquals(..Holds(table, "s"), 1, "SELECT on " _ table)
        Do $$$AssertEquals(..Holds(table, "i"), 0, "no INSERT on " _ table)
        Do $$$AssertEquals(..Holds(table, "u"), 0, "no UPDATE on " _ table)
        Do $$$AssertEquals(..Holds(table, "d"), 0, "no DELETE on " _ table)
        Do $$$AssertEquals(..Holds(table, "a"), 0, "no ALTER on " _ table)
    }
    Do $$$AssertEquals(..Holds("SC_Data.SalesOrder", "s"), 0, "no SELECT on SC_Data.SalesOrder")
}

Method TestASecondApplyChangesNothing()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.BiReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "the account is made")
    Set before = ..Snapshot()
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.BiReaderRole).Apply(), "Apply runs again")
    Do $$$AssertEquals(..Snapshot(), before, "the role's resources and the account are as they were")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.BiReaderRole).Ensure(##class(OcuDocket.Ops.ServiceAccount).NewPassword()), "Ensure runs again on the account that exists")
    Do $$$AssertEquals(..Snapshot(), before, "the existing account still holds only the role, as it did")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "OcuDocket_BiReader", "and no other role was added")
    Do $$$AssertEquals(..Holds("SC_Data.SupplyShipment", "s"), 1, "the grant stands")
    Do $$$AssertEquals(..Holds("SC_Data.SalesOrder", "s"), 0, "and no other table was granted")
}

Method TestNoPasswordMakesNoAccount()
{
    If '..Made Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.BiReaderRole).Ensure(""), "an empty password is not an error")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "", "no account is made")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).Env($Parameter("OcuDocket.Ops.BiReaderRole", "PasswordVariable"), ""), "", "the instance's environment holds no password for it")
}

Method TestAnAccountOfThatNameWithAnotherRoleIsRefused()
{
    If '..Made Quit
    Set password = ##class(OcuDocket.Ops.ServiceAccount).NewPassword()
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).EnsureAccount(..Account(), password, "OcuDocket_User", "Other", "OcuDocket_User", ""), "an account of the name that holds another role is made")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Ops.BiReaderRole).Ensure(password), "the BI account is not made over it")
    Do $$$AssertEquals(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..Account()), "OcuDocket_User", "its role is unchanged")
    Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount(..Account())
}

}
