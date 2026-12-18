/// The role and the account of the external BI tool: a role that reads exactly three product tables over an SQL connection, and the
/// account that Superset connects with. The role holds no resource, which is the measured minimum for an SQL connection to the
/// namespace SC (the service %Service_SQL is open to every account, and a table privilege carries the read of the database), and
/// the SQL privilege SELECT on the tables of Tables, nothing else. The account holds only this role. It is made only
/// when the environment variable OCUDOCKET_BI_PASSWORD is not empty (the Docker install, with Superset), so a plain stack and the
/// package manager's install have the role and no account. The password is never logged or returned.
Class OcuDocket.Ops.BiReaderRole Extends OcuDocket.Ops.RoleDeclaration
{

Parameter Step = "0";

Parameter RoleName = "OcuDocket_BiReader";

Parameter Description = "OcuDocket: reads the tables of the BI report over SQL";

/// The tables the role may SELECT from, separated by commas. The supplier report reads these three: the shipments, the supplier names, and the shipment lines for the purchase order. A report that reads another table adds it here.
Parameter Tables = "SC_Data.SupplyShipment,SC_Data.Supplier,SC_Data.SupplyShipmentLine";

/// The account's name. It has an underscore, so that an SQL GRANT needs no quoted identifier.
Parameter AccountName = "ocudocket_bi";

/// The account's full name.
Parameter FullName = "OcuDocket BI reader";

/// The environment variable that holds the account's password.
Parameter PasswordVariable = "OCUDOCKET_BI_PASSWORD";

/// The stop message for an existing account of the name that is not OcuDocket's.
Parameter ConflictAdvice = "Remove or rename that account, and install again.";

/// Makes the role with its resources, grants it SELECT on Tables, and, when the password variable is not empty, makes or updates
/// the account.
ClassMethod Apply() As %Status
{
    Set sc = ##super()
    If $$$ISOK(sc) Set sc = ..GrantTables()
    If $$$ISOK(sc) Set sc = ..Ensure(##class(OcuDocket.Core.Config).Env(..#PasswordVariable, ""))
    Quit sc
}

/// Grants SELECT on each table of Tables to the role. A grant that is already there changes nothing.
ClassMethod GrantTables() As %Status
{
    Set sc = $$$OK
    For i = 1:1:$Length(..#Tables, ",") {
        Set table = $Piece(..#Tables, ",", i)
        Set result = ##class(%SQL.Statement).%ExecDirect(, "GRANT SELECT ON " _ table _ " TO " _ ..#RoleName)
        If result.%SQLCODE < 0 Set sc = $$$ADDSC(sc, $$$ERROR($$$GeneralError, "The role " _ ..#RoleName _ " could not be granted SELECT on " _ table _ " (SQLCODE " _ result.%SQLCODE _ ")."))
    }
    Quit sc
}

/// Makes or updates the account with the given password, holding only the role. An empty password makes nothing. An existing
/// account of the name that holds any other role is an error.
ClassMethod Ensure(password As %String) As %Status
{
    If password = "" Quit $$$OK
    Quit ##class(OcuDocket.Ops.Installer).EnsureAccount(..#AccountName, password, ..#RoleName, ..#FullName, ..#RoleName, ..#ConflictAdvice)
}

/// Removes the account when it is OcuDocket's (it holds only the role), and the full name that EnsureAccount recorded for the
/// name. Nothing else. It is for the tier 2 test.
ClassMethod Remove()
{
    Try {
        If ##class(OcuDocket.Ops.Installer).HoldsOnly(##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..#AccountName), ..#RoleName) {
            Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount(..#AccountName)
        }
    } Catch {
    }
    Do ##class(OcuDocket.Core.Config).RecordFullName(..#AccountName, "")
}

}
