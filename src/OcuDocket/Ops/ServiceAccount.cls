/// OcuDocket's one service account, the identity of every call to the product's REST APIs. It is not the superuser and never
/// holds %All. After an install it holds the data API's and the analytics API's roles. It holds the data model API's write
/// role (AdminRole) only while the installer runs declarations: Raise() adds it and Lower() takes it away. Every Raise() sets
/// a new password, a random one that only the instance holds, as the interoperability credential Product.Client names. A repeat
/// install keeps a password that still works: Keep() adds the third role and leaves the password and the credential as they
/// are, and the installer calls it instead of Raise() when Works() says the stored credential signs in. The password is never
/// in an environment variable, a file, a log or an output.
Class OcuDocket.Ops.ServiceAccount Extends %RegisteredObject
{

/// The account's name. It has an underscore, so that an SQL GRANT needs no quoted identifier.
Parameter Name = "ocudocket_service";

/// The account's full name.
Parameter FullName = "OcuDocket service account";

/// The roles it holds after an install: the data API's and the analytics API's.
Parameter Roles = "SC_SC_API_CRUD,SC_SC_API_Analytics";

/// The role that lets it write the data model, held only while the installer runs.
Parameter AdminRole = "SC_SC_API_Datamodel_Admin";

/// The bytes of randomness in a new password: its Base64 is 32 characters.
Parameter PasswordBytes = 24;

/// The stop message for an existing account of the name that is not OcuDocket's.
Parameter ConflictAdvice = "Remove or rename that account, and install again.";

/// Creates the account, or changes the one that is OcuDocket's, so that it holds Roles and AdminRole, with a new password; and
/// stores the password with the account's name as the credential. An existing account of the name that holds any other role
/// is an error.
ClassMethod Raise() As %Status
{
    Set sc = $$$OK
    Try {
        Set sc = ..Grant(..NewPassword())
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The account holds Roles and AdminRole, as after Raise(), and its password and the credential stay exactly as they are. It is
/// for a repeat install whose stored credential still signs in (Works()). The account must exist: a missing account is an error.
ClassMethod Keep() As %Status
{
    Set sc = $$$OK
    Try {
        If '..Exists() {
            Set sc = $$$ERROR($$$GeneralError, "The service account " _ ..#Name _ " does not exist.")
        } Else {
            Set sc = ..Grant("")
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Whether the stored credential signs in: a read of a record that does not exist through the data API (Product.DataApi) with
/// the credential answers not-found, which only an authenticated call gets. A missing credential, a refused password and a
/// call that cannot be sent all answer 0. It changes nothing and holds or prints no password.
ClassMethod Works() As %Boolean
{
    Set works = 0
    Try {
        Set sc = ##class(OcuDocket.Product.DataApi).Get("productinventories", "zz-none", .record)
        Set works = ($$$ISOK(sc) || (##class(OcuDocket.Api.CodedError).CodeOf(sc) = "not-found"))
    } Catch {
        Set works = 0
    }
    Quit works
}

/// The account's roles, Roles and AdminRole, and, when the password is not empty, the password and the credential with it.
ClassMethod Grant(password As %String) As %Status [ Private ]
{
    Set sc = ##class(OcuDocket.Ops.Installer).EnsureAccount(..#Name, password, ..#Roles _ "," _ ..#AdminRole, ..#FullName, ..#Roles _ "," _ ..#AdminRole, ..#ConflictAdvice)
    If $$$ISOK(sc) && (password '= "") Set sc = ##class(Ens.Config.Credentials).SetCredential(##class(OcuDocket.Product.Client).#CredentialsId, ..#Name, password, 1)
    Quit sc
}

/// The account holds Roles only. Its password stays as it is. An account that does not exist is left alone.
ClassMethod Lower() As %Status
{
    Set sc = $$$OK
    Try {
        If ..Exists() Set sc = ##class(OcuDocket.Ops.Installer).EnsureAccount(..#Name, "", ..#Roles, ..#FullName, ..#Roles _ "," _ ..#AdminRole, ..#ConflictAdvice)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Removes the account when it is OcuDocket's (it holds only Roles and AdminRole), and removes the credential. Nothing else.
ClassMethod Remove()
{
    Try {
        If ..IsOurs() Do ..DeleteAccount()
    } Catch {
    }
    Try {
        Set id = ##class(OcuDocket.Product.Client).#CredentialsId
        If ##class(Ens.Config.Credentials).%ExistsId(id) Do ##class(Ens.Config.Credentials).%DeleteId(id)
    } Catch {
    }
}

/// Deletes the account of the name, the service account when no name is given. It switches to %SYS itself.
ClassMethod DeleteAccount(name As %String = {..#Name})
{
    New $Namespace
    Set $Namespace = "%SYS"
    Do ##class(Security.Users).Delete(name)
}

/// The roles the account of the name (the service account when no name is given) holds, comma separated; empty when it does
/// not exist.
ClassMethod RolesHeld(name As %String = {..#Name}) As %String
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set held = ""
    If ##class(Security.Users).Exists(name) {
        Do ##class(Security.Users).Get(name, .properties)
        Set held = $Get(properties("Roles"))
    }
    Quit held
}

/// Whether an account of the name exists.
ClassMethod Exists() As %Boolean
{
    New $Namespace
    Set $Namespace = "%SYS"
    Quit ##class(Security.Users).Exists(..#Name)
}

/// Whether the account exists and holds only the roles OcuDocket gives it.
ClassMethod IsOurs() As %Boolean
{
    Quit ##class(OcuDocket.Ops.Installer).HoldsOnly(..RolesHeld(), ..#Roles _ "," _ ..#AdminRole)
}

/// A new password: the Base64 of random bytes. It is returned to the caller and never kept here.
ClassMethod NewPassword() As %String
{
    Quit $SYSTEM.Encryption.Base64Encode($SYSTEM.Encryption.GenCryptRand(..#PasswordBytes))
}

}
